import { changeStatus as changeBookingStatus } from "./bookings-management.service.js";
import { uploadAsset, validateFile } from "../media/cloudinary.service.js";
import { randomUUID } from "node:crypto";
import { decide as decideService } from "./service-approval.service.js";
import { decideVendor } from "./vendor-verification.service.js";
import { z } from "zod";
import { sequelize } from "../../config/database.js";
import { getResource } from "./admin.resources.js";
import * as repo from "./admin.repository.js";
import { reviewInput, actionInput, recordInput } from "./admin.validation.js";
import { requireRole } from "../../middleware/auth.middleware.js";
import { platformFeeAmount } from "../bookings/platform-fee.js";
const error = (message, status = 400) => {
  throw Object.assign(new Error(message), { status });
};
export const validId = (r, id) =>
  r.id.endsWith("Id") &&
  ["CategoryId", "SubCategoryId", "AuditLogId", "WishlistId"].includes(r.id)
    ? z.coerce.number().int().positive().parse(id)
    : z.guid().parse(id);
export async function categoryDetails(id, ctx) {
  requireRole(ctx, "ADMIN");
  const category = getResource("categories");
  id = validId(category, id);
  const [row] = await repo.select(
    `SELECT t.CategoryId AS id,${Object.entries(category.fields)
      .map(([name, column]) => `${column} AS [${name}]`)
      .join(",")},t.CreatedAt AS createdAt,t.UpdatedAt AS updatedAt FROM dbo.Categories t WHERE t.CategoryId=:id`,
    { id },
  );
  if (!row) error("Category not found.", 404);
  return row;
}
export async function reviewVendor(
  id,
  input,
  ctx,
  withTransaction = repo.transaction,
) {
  const body = reviewInput.parse(input);
  return decideVendor(
    id,
    body.status,
    {
      expectedStatus: body.expectedStatus,
      reason: body.reason,
      notes: body.note,
    },
    ctx,
    withTransaction,
  );
}
export async function action(name, id, input, ctx) {
  requireRole(ctx, "ADMIN");
  if(name==='reviews') error('Use the audited review moderation endpoints.');
  const r = getResource(name);
  validId(r, id);
  const body = actionInput.parse(input);
  if (!r.actions?.includes(body.action)) error("This action is not supported.");
  if (["vendors", "applications"].includes(name))
    error("Use the vendor review endpoint.");
  if (name === "services")
    return decideService(
      id,
      { Approved: "approve", Rejected: "reject", Suspended: "suspend" }[
        body.action
      ],
      {
        expectedStatus: body.expectedStatus,
        reason: body.note,
        notes: body.note,
      },
      ctx,
    );
  if (name === "bookings") {
    const current = await repo.select(
      "SELECT UpdatedAt,BookingStatus FROM dbo.Booking WHERE BookingId=:id",
      { id },
    );
    if (!current.length) error("Booking not found.", 404);
    if (current[0].BookingStatus !== body.expectedStatus)
      error("Booking changed. Refresh before continuing.", 409);
    return changeBookingStatus(
      id,
      body.action,
      {
        expectedUpdatedAt: new Date(current[0].UpdatedAt).toISOString(),
        reason: body.note,
        notes: body.note,
      },
      ctx,
    );
  }
  return repo.transaction(async (tx) => {
    const old = await repo.lockRecord(r, id, tx);
    const previous =
      name === "customers"
        ? old.IsBlocked
          ? "Blocked"
          : old.IsActive
            ? "Active"
            : "Inactive"
        : r.statusValues
          ? Object.keys(r.statusValues).find(
              (k) => r.statusValues[k] === Number(old[r.statusColumn]),
            )
          : old[r.statusColumn];
    if (previous !== body.expectedStatus)
      error("This record changed. Refresh before continuing.", 409);
    const values = {};
    if (name === "sub-categories" && body.action === "Active") {
      const [parent] = await repo.select(
        "SELECT CategoryId FROM dbo.Categories WITH(UPDLOCK,HOLDLOCK) WHERE CategoryId=:category AND IsActive=1",
        { category: old.CategoryId },
        tx,
      );
      if (!parent) error("Activate the parent category first.", 409);
    }
    if (name === "customers") {
      const [admin] = await repo.select(
        "SELECT COUNT(*) AS total FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId WHERE ur.UserId=:id AND r.RoleCode='ADMIN'",
        { id },
        tx,
      );
      if (admin.total || id === ctx.auth.user.id)
        error("Admin accounts cannot be blocked here.");
      values.IsBlocked = body.action === "Block" ? 1 : 0;
      if (values.IsBlocked)
        await sequelize.query(
          "UPDATE dbo.AuthSessions SET revokedAt=SYSUTCDATETIME() WHERE userId=:id",
          { replacements: { id }, transaction: tx },
        );
    } else {
      values[r.statusColumn] = r.statusValues
        ? r.statusValues[body.action]
        : body.action;
      if (name === "documents")
        Object.assign(values, {
          VerifiedBy: ctx.auth.user.id,
          VerifiedAt: new Date(),
          RejectionReason: body.action === "Rejected" ? body.note : null,
        });
    }
    if (!["coupons", "offers"].includes(name)) values.UpdatedAt = new Date();
    await repo.update(r, id, values, tx);
    await repo.auditAdmin(
      ctx,
      "ADMIN_STATUS_CHANGED",
      r.table,
      id,
      { status: previous },
      { status: body.action, note: body.note },
      tx,
    );
    return { message: "Changes saved." };
  });
}
export async function save(name, id, input, ctx) {
  requireRole(ctx, "ADMIN");
  const r = getResource(name);
  if (!r.editable) error("Editing is not available for this resource.");
  if (id) validId(r, id);
  const body = recordInput.parse(input);
  if (name !== "categories" && (body.imageBase64 || body.removeImage !== undefined))
    error("Image uploads are only supported for categories.");
  if (body.imageBase64 && body.removeImage) error("Choose an image or remove the existing one.");
  if (body.imageBase64) validateFile(body.imageBase64, true);
  if (["categories", "sub-categories"].includes(name) && !body.code)
    error("A category code is required.");
  if (name === "sub-categories" && !body.categoryId)
    error("Select a parent category.");
  if (
    ["offers", "coupons"].includes(name) &&
    (!body.startDate ||
      !body.endDate ||
      !body.discountType ||
      body.discountValue === undefined)
  )
    error("Complete the discount and validity dates.");
  return repo.transaction(async (tx) => {
    const old = id ? await repo.lockRecord(r, id, tx) : null;
    if (["categories", "sub-categories"].includes(name)) {
      if (
        name === "categories" &&
        /^AUTH_SERVICE_\d+$/.test(old?.CategoryCode || "") &&
        old.CategoryCode !== body.code
      )
        error(
          "The stable code of a built-in service category cannot be changed. Its display name, description, icon and order can be edited.",
          409,
        );
      if (!/^[A-Za-z0-9_-]+$/.test(body.code))
        error(
          "Category code/slug may contain only letters, numbers, hyphens and underscores.",
        );
      if (name === "sub-categories") {
        const [parent] = await repo.select(
          "SELECT CategoryId FROM dbo.Categories WITH(UPDLOCK,HOLDLOCK) WHERE CategoryId=:parent",
          { parent: body.categoryId },
          tx,
        );
        if (!parent) error("Parent category not found.", 400);
        if (old && old.CategoryId !== body.categoryId) {
          const [used] = await repo.select(
            "SELECT TOP(1) ServiceId FROM dbo.Services WHERE SubCategoryId=:id",
            { id },
            tx,
          );
          if (used)
            error(
              "A subcategory used by services cannot be moved to another parent.",
              409,
            );
        }
      }
      const [duplicate] = await repo.select(
        `SELECT TOP(1) [${r.id}] FROM dbo.[${r.table}] WITH(UPDLOCK,HOLDLOCK) WHERE [${r.id}]<>:id AND (${name === "categories" ? "CategoryCode" : "SubCategoryCode"}=:code OR (${name === "sub-categories" ? "CategoryId=:parent AND " : ""}${name === "categories" ? "CategoryName" : "SubCategoryName"}=:name))`,
        {
          id: id || 0,
          code: body.code,
          name: body.name,
          parent: body.categoryId || 0,
        },
        tx,
      );
      if (duplicate) error("This category name or code already exists.", 409);
    }
    if (
      old?.UpdatedAt &&
      (!body.expectedUpdatedAt ||
        new Date(old.UpdatedAt).getTime() !==
          new Date(body.expectedUpdatedAt).getTime())
    )
      error("This record changed. Refresh before editing.", 409);
    const values = Object.fromEntries(
      Object.entries(r.editable)
        .filter(([key]) => body[key] !== undefined)
        .map(([key, column]) => [column, body[key]]),
    );
    if (name === "categories") {
      if (body.sellEnabled !== undefined) values.AllowAddToCart = body.sellEnabled ? 1 : 0;
      if (body.removeImage) values.ImageUrl = null;
      else if (body.imageBase64) {
        const asset = await uploadAsset(body.imageBase64, true, {
          publicId: `wedding-marketplace/admin/categories/${randomUUID()}`,
        });
        values.ImageUrl = asset.url;
      }
    }
    if (old) {
      if (old.UpdatedAt) values.UpdatedAt = new Date();
      await repo.update(r, id, values, tx);
    } else {
      const [created] = await repo.insert(r, values, tx);
      id = created.id;
    }
    await repo.auditAdmin(
      ctx,
      old ? "ADMIN_RECORD_UPDATED" : "ADMIN_RECORD_CREATED",
      r.table,
      id,
      null,
      { ...body, imageBase64: undefined, ...(values.ImageUrl !== undefined ? { image: values.ImageUrl } : {}) },
      tx,
    );
    return { id, message: "Changes saved." };
  });
}
export async function settings() {
  const rows = await repo.select(
    "SELECT SettingKey AS [key],SettingValue AS value FROM dbo.PlatformSettings",
  );
  return Object.fromEntries(rows.map((r) => [r.key, r.value]));
}
export async function saveSettings(input, ctx) {
  requireRole(ctx, "ADMIN");
  const body = z
    .object({
      platformName: z.string().trim().min(2).max(100),
      supportEmail: z.email().max(320),
      timezone: z.literal("Asia/Kolkata"),
      currency: z.literal("INR"),
      bookingPlatformFeeAmount: platformFeeAmount.optional(),
    })
    .strict()
    .parse(input);
  await repo.transaction(async (tx) => {
    for (const [key, value] of Object.entries(body))
      await sequelize.query(
        "UPDATE dbo.PlatformSettings WITH(UPDLOCK,SERIALIZABLE) SET SettingValue=:value,UpdatedAt=SYSUTCDATETIME() WHERE SettingKey=:key; IF @@ROWCOUNT=0 INSERT INTO dbo.PlatformSettings(SettingKey,SettingValue) VALUES(:key,:value)",
        { replacements: { key, value: String(value) }, transaction: tx },
      );
    await repo.auditAdmin(
      ctx,
      "ADMIN_SETTINGS_UPDATED",
      "PlatformSettings",
      "platform",
      null,
      body,
      tx,
    );
  });
  return { message: "Settings saved." };
}
