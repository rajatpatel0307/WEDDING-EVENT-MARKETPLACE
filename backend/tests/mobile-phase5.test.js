import test from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import express from "express";
import { sequelize } from "../src/config/database.js";
import {
  installmentOptions,
  paymentSummary,
} from "../src/modules/payments/mobile-summary.js";
import {
  deviceInput,
  registerDevice,
  removeDevice,
  pushEnvelope,
  invalidPushToken,
  deliverPushBatch,
} from "../src/modules/notifications/push.service.js";
import { createCommunicationRouter } from "../src/modules/messaging/communication.routes.js";
import { paymentReceiptPdf } from "../src/modules/payments/payment-receipt.js";
import { createServer } from "node:http";
import { io as clientSocket } from "socket.io-client";
import { attachCommunicationServer } from "../src/modules/messaging/socket-server.js";
import { Session, User, Limit } from "../src/models/index.js";
import { sign } from "../src/config/jwt.js";
import { cookieNames } from "../src/modules/auth/token.service.js";
import { allowedOrigins } from "../src/config/environment.js";
const userId = randomUUID(),
  sid = randomUUID(),
  record = randomUUID(),
  registrationId = randomUUID();
const user = {
  id: userId,
  active: true,
  blocked: false,
  emailVerified: true,
  roles: [{ code: "CUSTOMER", active: true }],
};
const ctx = { auth: { user, session: { id: sid } } };
const token = "test_registration_token_" + "a".repeat(100);
function fakeTx(t) {
  t.mock.method(sequelize, "transaction", async (fn) =>
    fn({ id: randomUUID(), afterCommit() {} }),
  );
}

test("mobile options use existing advance/percentage/custom bounds without currency rounding in clients", () => {
  const booking = {
    BookingStatus: "Accepted",
    RemainingAmount: "100.01",
    AdvanceAmount: "30.00",
    PaidAmount: "10.00",
  };
  assert.deepEqual(
    installmentOptions(booking).find((o) => o.mode === "advance"),
    { mode: "advance", amountMinor: 2000 },
  );
  assert.equal(
    installmentOptions(booking).find((o) => o.mode === "25").amountMinor,
    2500,
  );
  assert.equal(
    installmentOptions(booking).find((o) => o.mode === "balance").amountMinor,
    10001,
  );
  assert.deepEqual(
    installmentOptions({ ...booking, BookingStatus: "Cancelled" }),
    [],
  );
  assert.deepEqual(
    installmentOptions({ ...booking, RemainingAmount: "0.00" }),
    [],
  );
});
test("summary denies foreign and malformed order access before disclosing provider references", async (t) => {
  let calls = 0;
  t.mock.method(sequelize, "query", async (sql, options) => {
    calls++;
    assert.match(sql, /CustomerId=:customer/);
    assert.equal(options.replacements.customer, userId);
    return [];
  });
  await assert.rejects(() => paymentSummary("order", record, ctx), {
    status: 404,
  });
  assert.equal(calls, 1);
  await assert.rejects(() => paymentSummary("order", "bad", ctx));
  await assert.rejects(() => paymentSummary("order", record, {}));
  assert.equal(calls, 1);
});
test("device schema refuses identity overrides and missing validated sessions", async () => {
  assert.ok(
    deviceInput.safeParse({ registrationId, token, platform: "android" })
      .success,
  );
  for (const extra of [
    { userId },
    { sessionId: sid },
    { platform: "web" },
    { token: "short" },
  ])
    assert.equal(
      deviceInput.safeParse({
        registrationId,
        token,
        platform: "android",
        ...extra,
      }).success,
      false,
    );
  await assert.rejects(
    () =>
      registerDevice(
        { registrationId, token, platform: "android" },
        { auth: { user } },
      ),
    { status: 401 },
  );
});
test("device association binds the authenticated session, serializes reassignment, and rejects another owner", async (t) => {
  fakeTx(t);
  const calls = [];
  t.mock.method(sequelize, "query", async (sql, o) => {
    calls.push({ sql, o });
    return [];
  });
  assert.deepEqual(
    await registerDevice({ registrationId, token, platform: "ios" }, ctx),
    { registrationId },
  );
  const write = calls.find((c) => c.sql.includes("INSERT dbo.PushDevices"));
  assert.equal(write.o.replacements.user, userId);
  assert.equal(write.o.replacements.session, sid);
  assert.ok(calls.some((c) => c.sql.includes("sp_getapplock")));
  t.mock.method(sequelize, "query", async (sql) =>
    sql.startsWith("SELECT UserId")
      ? [{ UserId: randomUUID(), SessionId: sid }]
      : [],
  );
  await assert.rejects(
    () => registerDevice({ registrationId, token, platform: "ios" }, ctx),
    { status: 409 },
  );
});
test("device removal cannot remove another user's or session's association", async (t) => {
  t.mock.method(sequelize, "query", async (sql, o) => {
    assert.match(sql, /UserId=:user AND SessionId=:session/);
    assert.deepEqual(o.replacements, {
      id: registrationId,
      user: userId,
      session: sid,
    });
    return [];
  });
  assert.deepEqual(await removeDevice(registrationId, ctx), { removed: true });
});
test("push payloads contain opaque identifiers with no message text, URLs or financial details", () => {
  const envelope = pushEnvelope({
    Token: token,
    NotificationId: record.toUpperCase(),
    RegistrationId: registrationId.toUpperCase(),
    Message: "private text",
    Amount: 999,
  });
  assert.deepEqual(envelope.data, { notificationId: record, registrationId });
  assert.equal(envelope.notification, undefined);
  assert.equal(envelope.apns.payload.aps.contentAvailable, true);
  assert.equal(JSON.stringify(envelope).includes("private text"), false);
  assert.equal(
    invalidPushToken({ code: "messaging/registration-token-not-registered" }),
    true,
  );
  assert.equal(invalidPushToken({ code: "messaging/internal-error" }), false);
});
test("push delivery leases committed notifications, filters revoked sessions, and removes invalid tokens", async (t) => {
  fakeTx(t);
  const sqls = [];
  let picked = false;
  t.mock.method(sequelize, "query", async (sql) => {
    sqls.push(sql);
    if (sql.startsWith("SELECT TOP(1) p.NotificationId") && !picked) {
      picked = true;
      return [
        {
          NotificationId: record,
          RegistrationId: registrationId,
          Token: token,
          Attempts: 0,
        },
      ];
    }
    return [];
  });
  let sent = 0;
  const result = await deliverPushBatch({
    limit: 1,
    send: async () => {
      sent++;
      throw { code: "messaging/registration-token-not-registered" };
    },
  });
  assert.equal(sent, 1);
  assert.equal(result.delivered, 0);
  assert.ok(
    sqls.some(
      (s) =>
        s.includes("s.revokedAt IS NULL") &&
        s.includes("s.expiresAt>SYSUTCDATETIME()") &&
        s.includes("u.IsBlocked=0"),
    ),
  );
  assert.ok(sqls.some((s) => s.includes("LeaseUntil=DATEADD(minute,2")));
  assert.ok(
    sqls.some((s) =>
      s.includes("Token='' WHERE RegistrationId=:rid AND Token=:token"),
    ),
  );
});
test("PDF receipts require owned verified captured payments", async (t) => {
  t.mock.method(sequelize, "query", async (sql, o) => {
    if (sql.includes("FROM dbo.Payments p JOIN dbo.Booking")) {
      assert.equal(o.replacements.id, userId);
      return [
        {
          id: record,
          reference: "pay_TEST",
          booking: "TEST-1",
          amount: "12.34",
          currency: "INR",
          method: "upi",
          status: "Success",
          createdAt: new Date(),
        },
      ];
    }
    return [];
  });
  const pdf = await paymentReceiptPdf(record, ctx);
  assert.equal(pdf.subarray(0, 5).toString(), "%PDF-");
  t.mock.method(sequelize, "query", async (sql) =>
    sql.includes("FROM dbo.Payments p JOIN dbo.Booking")
      ? [{ status: "Failed" }]
      : [],
  );
  await assert.rejects(() => paymentReceiptPdf(record, ctx), { status: 409 });
});
test("notification lookup checks ownership, does not shadow unread-count, and device writes retain CSRF guards", async (t) => {
  const queries = [];
  t.mock.method(sequelize, "query", async (sql, o) => {
    queries.push({ sql, o });
    return sql.startsWith("SELECT COUNT") ? [{ count: 2 }] : [];
  });
  const app = express();
  app.use(
    "/api/communication",
    createCommunicationRouter({
      authenticateRequest: async (req) =>
        req.get("x-test-user") ? ctx.auth : null,
    }),
  );
  const server = app.listen(0, "127.0.0.1");
  await new Promise((r) => server.once("listening", r));
  t.after(() => new Promise((r) => server.close(r)));
  const root = `http://127.0.0.1:${server.address().port}/api/communication`,
    headers = { "x-test-user": "yes", "x-communication-role": "Customer" };
  assert.equal(
    (
      await fetch(`${root}/notifications/unread-count`, { headers }).then((r) =>
        r.json(),
      )
    ).data.count,
    2,
  );
  assert.equal(
    (await fetch(`${root}/notification-details/${record}`, { headers })).status,
    404,
  );
  assert.equal(queries.at(-1).o.replacements.user, userId);
  assert.equal(
    (await fetch(`${root}/notification-details/${record}`)).status,
    401,
  );
  assert.equal(
    (await fetch(`${root}/devices`, { method: "POST", headers, body: "{}" }))
      .status,
    403,
  );
});

test(
  "native websocket cookies authenticate; invalid/expired sessions, foreign rooms, and revoked sockets fail closed",
  { timeout: 15000 },
  async (t) => {
    process.env.JWT_SECRET ||=
      "isolated-phase5-socket-test-key-00000000000000000000";
    let revoked = false;
    t.mock.method(Session, "findByPk", async (id) =>
      id === sid
        ? {
            id: sid,
            userId,
            expiresAt: new Date(Date.now() + 60000),
            revokedAt: revoked ? new Date() : null,
          }
        : null,
    );
    t.mock.method(User, "findByPk", async () => user);
    t.mock.method(Limit, "findByPk", async () => ({
      count: 0,
      expiresAt: new Date(Date.now() + 60000),
      save: async () => {},
    }));
    t.mock.method(sequelize, "transaction", async (first, second) =>
      (typeof first === "function" ? first : second)({
        id: randomUUID(),
        afterCommit() {},
      }),
    );
    t.mock.method(sequelize, "query", async (sql, options) => {
      if (sql.includes("SELECT c.*,v.UserId"))
        return options.replacements.id === record
          ? [
              {
                ConversationId: record,
                CustomerId: userId,
                VendorUserId: randomUUID(),
              },
            ]
          : [];
      return [];
    });
    const server = createServer(),
      io = attachCommunicationServer(server);
    server.listen(0, "127.0.0.1");
    await new Promise((resolve) => server.once("listening", resolve));
    t.after(() => new Promise((resolve) => io.close(resolve)));
    const url = `http://127.0.0.1:${server.address().port}`,
      origin = allowedOrigins()[0];
    function connect(token, requestOrigin = origin) {
      const socket = clientSocket(url, {
        transports: ["websocket"],
        forceNew: true,
        reconnection: false,
        timeout: 1500,
        extraHeaders: {
          Origin: requestOrigin,
          Cookie: `${cookieNames.access}=${token}`,
        },
      });
      t.after(() => socket.disconnect());
      return {
        socket,
        ready: new Promise((resolve) => {
          socket.once("connect", () => resolve(true));
          socket.once("connect_error", () => resolve(false));
        }),
      };
    }
    assert.equal(await connect("invalid").ready, false);
    assert.equal(
      await connect(sign({ sub: userId, sid, purpose: "access" }, -1)).ready,
      false,
    );
    assert.equal(
      await connect(
        sign({ sub: userId, sid, purpose: "access" }, "1m"),
        "https://foreign.example",
      ).ready,
      false,
    );
    const valid = connect(sign({ sub: userId, sid, purpose: "access" }, "1m"));
    assert.equal(await valid.ready, true);
    const join = await valid.socket
      .timeout(2000)
      .emitWithAck("join_conversation", { conversationId: record });
    assert.equal(join.ok, true);
    const foreign = await valid.socket
      .timeout(2000)
      .emitWithAck("join_conversation", { conversationId: randomUUID() });
    assert.equal(foreign.ok, false);
    const disconnected = new Promise((resolve) =>
      valid.socket.once("disconnect", resolve),
    );
    revoked = true;
    valid.socket.emit("typing_start", { conversationId: record });
    await disconnected;
    assert.equal(valid.socket.connected, false);
    assert.equal(
      await connect(sign({ sub: userId, sid, purpose: "access" }, "1m")).ready,
      false,
    );
  },
);
