import { createHash } from "node:crypto";
import { z } from "zod";
import { sequelize } from "../../config/database.js";
import { requireAuth } from "../../middleware/auth.middleware.js";
import { query } from "./notification-center.service.js";

export const deviceInput = z
  .object({
    registrationId: z.guid(),
    token: z
      .string()
      .min(20)
      .max(2048)
      .regex(/^[A-Za-z0-9_:.-]+$/),
    platform: z.enum(["android", "ios"]),
  })
  .strict();
const fail = (message, status) => {
  throw Object.assign(new Error(message), { status });
};
export async function registerDevice(input, ctx) {
  const user = requireAuth(ctx),
    b = deviceInput.parse(input);
  if (!ctx.auth.session?.id) fail("A validated session is required.", 401);
  const hash = createHash("sha256").update(b.token).digest("hex");
  return sequelize.transaction(async (tx) => {
    // Serialize token reassignment and registration rotation across accounts/devices.
    await query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestPushRegistration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Device registration busy',1;",
      {},
      tx,
    );
    const [old] = await query(
      "SELECT UserId,SessionId FROM dbo.PushDevices WHERE RegistrationId=:id",
      { id: b.registrationId },
      tx,
    );
    if (
      old &&
      (old.UserId.toLowerCase() !== user.id.toLowerCase() ||
        old.SessionId.toLowerCase() !== ctx.auth.session.id.toLowerCase())
    )
      fail("Choose a new device registration.", 409);
    // Keep delivery history; remove the retired token value and free its unique hash.
    await query(
      "UPDATE dbo.PushDevices SET IsActive=0,Token='',TokenHash=CONVERT(char(36),RegistrationId),UpdatedAt=SYSUTCDATETIME() WHERE TokenHash=:hash AND RegistrationId<>:id",
      { hash, id: b.registrationId },
      tx,
    );
    await query(
      `IF EXISTS(SELECT 1 FROM dbo.PushDevices WHERE RegistrationId=:id)
      UPDATE dbo.PushDevices SET Token=:token,TokenHash=:hash,IsActive=1,Platform=:platform,UpdatedAt=SYSUTCDATETIME() WHERE RegistrationId=:id;
      ELSE INSERT dbo.PushDevices(RegistrationId,UserId,SessionId,Token,TokenHash,Platform) VALUES(:id,:user,:session,:token,:hash,:platform);`,
      {
        id: b.registrationId,
        user: user.id,
        session: ctx.auth.session.id,
        token: b.token,
        hash,
        platform: b.platform,
      },
      tx,
    );
    return { registrationId: b.registrationId };
  });
}
export async function removeDevice(id, ctx) {
  const user = requireAuth(ctx);
  z.guid().parse(id);
  await query(
    "UPDATE dbo.PushDevices SET IsActive=0,Token='',UpdatedAt=SYSUTCDATETIME() WHERE RegistrationId=:id AND UserId=:user AND SessionId=:session",
    { id, user: user.id, session: ctx.auth.session?.id || null },
  );
  return { removed: true };
}
export function pushEnvelope(row) {
  // Data-only: the app checks its active registration before presenting anything.
  return {
    token: row.Token,
    data: {
      notificationId: row.NotificationId.toLowerCase(),
      registrationId: row.RegistrationId.toLowerCase(),
    },
    android: { priority: "high", ttl: 3600000 },
    apns: {
      headers: { "apns-push-type": "background", "apns-priority": "5" },
      payload: { aps: { contentAvailable: true } },
    },
  };
}
export function invalidPushToken(error) {
  return [
    "messaging/registration-token-not-registered",
    "messaging/invalid-registration-token",
  ].includes(error?.code);
}
let messaging;
async function firebaseMessaging() {
  if (!messaging) {
    const { initializeApp, applicationDefault, getApps } =
      await import("firebase-admin/app");
    const { getMessaging } = await import("firebase-admin/messaging");
    const app =
      getApps().find((a) => a.name === "marrynest-push") ||
      initializeApp({ credential: applicationDefault() }, "marrynest-push");
    messaging = getMessaging(app);
  }
  return messaging;
}
export async function deliverPushBatch({ send, limit = 20 } = {}) {
  if (!send) {
    const admin = await firebaseMessaging();
    send = (m) => admin.send(m);
  }
  // Existing committed notification records are the outbox source. No notification copies.
  await sequelize.transaction(async (tx) => {
    await query(
      `INSERT dbo.PushDeliveries(NotificationId,RegistrationId)
      SELECT TOP(200) n.NotificationId,d.RegistrationId FROM dbo.Notifications n JOIN dbo.PushDevices d ON d.UserId=n.UserId
      JOIN dbo.AuthSessions s ON s.id=d.SessionId JOIN dbo.Users u ON u.UserId=d.UserId
      WHERE d.IsActive=1 AND s.revokedAt IS NULL AND s.expiresAt>SYSUTCDATETIME() AND u.IsActive=1 AND u.IsBlocked=0 AND u.IsEmailVerified=1 AND EXISTS(SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId WHERE ur.UserId=u.UserId AND r.IsActive=1 AND r.RoleCode IN('ADMIN','CUSTOMER','VENDOR'))
      AND n.CreatedAt>=d.CreatedAt AND n.CreatedAt>DATEADD(hour,-24,SYSUTCDATETIME()) AND n.IsRead=0 AND n.DismissedAt IS NULL
      AND NOT EXISTS(SELECT 1 FROM dbo.PushDeliveries p WITH(UPDLOCK,HOLDLOCK) WHERE p.NotificationId=n.NotificationId AND p.RegistrationId=d.RegistrationId)
      ORDER BY n.CreatedAt,n.NotificationId`,
      {},
      tx,
    );
  });
  let delivered = 0;
  for (let i = 0; i < Math.min(limit, 50); i++) {
    const row = await sequelize.transaction(async (tx) => {
      const [r] = await query(
        `SELECT TOP(1) p.NotificationId,p.RegistrationId,d.Token,p.Attempts FROM dbo.PushDeliveries p WITH(UPDLOCK,READPAST,ROWLOCK)
        JOIN dbo.PushDevices d ON d.RegistrationId=p.RegistrationId JOIN dbo.AuthSessions s ON s.id=d.SessionId
        JOIN dbo.Users u ON u.UserId=d.UserId JOIN dbo.Notifications n ON n.NotificationId=p.NotificationId AND n.UserId=d.UserId
        WHERE p.Status='Pending' AND p.Attempts<5 AND (p.LeaseUntil IS NULL OR p.LeaseUntil<SYSUTCDATETIME()) AND (p.NextAttemptAt IS NULL OR p.NextAttemptAt<=SYSUTCDATETIME())
        AND d.IsActive=1 AND s.revokedAt IS NULL AND s.expiresAt>SYSUTCDATETIME() AND u.IsActive=1 AND u.IsBlocked=0 AND u.IsEmailVerified=1 AND EXISTS(SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId WHERE ur.UserId=u.UserId AND r.IsActive=1 AND r.RoleCode IN('ADMIN','CUSTOMER','VENDOR')) AND n.IsRead=0 AND n.DismissedAt IS NULL AND n.CreatedAt>DATEADD(hour,-24,SYSUTCDATETIME()) ORDER BY n.CreatedAt`,
        {},
        tx,
      );
      if (r)
        await query(
          "UPDATE dbo.PushDeliveries SET Attempts=Attempts+1,LeaseUntil=DATEADD(minute,2,SYSUTCDATETIME()) WHERE NotificationId=:nid AND RegistrationId=:rid",
          { nid: r.NotificationId, rid: r.RegistrationId },
          tx,
        );
      return r;
    });
    if (!row) break;
    const keys = { nid: row.NotificationId, rid: row.RegistrationId };
    try {
      await send(pushEnvelope(row));
      await query(
        "UPDATE dbo.PushDeliveries SET Status='Sent',LeaseUntil=NULL WHERE NotificationId=:nid AND RegistrationId=:rid",
        keys,
      );
      delivered++;
    } catch (error) {
      const invalid = invalidPushToken(error);
      await query(
        "UPDATE dbo.PushDeliveries SET Status=:status,LeaseUntil=NULL,NextAttemptAt=DATEADD(minute,5,SYSUTCDATETIME()) WHERE NotificationId=:nid AND RegistrationId=:rid",
        {
          ...keys,
          status: invalid || row.Attempts >= 4 ? "Failed" : "Pending",
        },
      );
      if (invalid)
        await query(
          "UPDATE dbo.PushDevices SET IsActive=0,Token='' WHERE RegistrationId=:rid AND Token=:token",
          { rid: row.RegistrationId, token: row.Token },
        );
    }
  }
  return { delivered };
}
export function startPushJobs() {
  let pending,
    stopped = false;
  const timer = setInterval(() => {
    if (pending || stopped) return;
    pending = deliverPushBatch()
      .catch(() => {
        console.error("Push delivery unavailable; check server configuration.");
      })
      .finally(() => {
        pending = null;
      });
  }, 30000);
  timer.unref();
  return async () => {
    stopped = true;
    clearInterval(timer);
    await pending;
  };
}
