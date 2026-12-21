import test from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { sequelize } from "../src/config/database.js";
import { bookingPlatformFee } from "../src/modules/bookings/platform-fee.js";
import { saveSettings } from "../src/modules/admin/admin.service.js";
import { createBooking, previewBooking, book } from "../src/modules/customers/workspace.operations.js";
import { cart } from "../src/modules/shopping/shopping.service.js";

const customerId = randomUUID(), serviceId = randomUUID(), vendorId = randomUUID(), eventId = randomUUID();
const context = (role) => ({ auth: { user: { id: customerId, active: true,
  emailVerified: true, roles: [{ code: role, active: true }] } }, req: { ip: "test" } });
const settings = { platformName: "MarryNest", supportEmail: "support@example.com",
  timezone: "Asia/Kolkata", currency: "INR" };

function insertedRow(sql, replacements) {
  const columns = sql.slice(sql.indexOf("(") + 1, sql.indexOf(")")).match(/\[([^\]]+)\]/g);
  return Object.fromEntries(columns.map((column, i) => [column.slice(1, -1), replacements[`v${i}`]]));
}

test("platform fees default to zero and reject malformed stored amounts", async t => {
  let rows = [];
  const tx = {};
  t.mock.method(sequelize, "query", async (sql, options) => {
    assert.equal(options.transaction, tx);
    assert.match(sql, /WITH\(HOLDLOCK\)/);
    return rows;
  });
  assert.equal(await bookingPlatformFee(tx), 0);
  for (const value of ["0", "10.50", "0.01"]) {
    rows = [{ SettingValue: value }];
    assert.equal(await bookingPlatformFee(tx), Number(value));
  }
  for (const value of ["", "-1", "10.001", "NaN", "100000001"]) {
    rows = [{ SettingValue: value }];
    await assert.rejects(() => bookingPlatformFee(tx), error => error.status === 503);
  }
});

test("only admins can save a nonnegative fixed INR fee; changes are audited", async t => {
  const calls = [];
  t.mock.method(sequelize, "transaction", async fn => fn({}));
  t.mock.method(sequelize, "query", async (sql, options) => { calls.push({ sql, options }); return []; });
  for (const role of ["CUSTOMER", "VENDOR"])
    await assert.rejects(() => saveSettings({ ...settings, bookingPlatformFeeAmount: 25 }, context(role)), /Access denied/);
  for (const value of [-1, 0.001, "", "-1", true, null, "invalid", 100000001])
    await assert.rejects(() => saveSettings({ ...settings, bookingPlatformFeeAmount: value }, context("ADMIN")));
  assert.equal(calls.length, 0);
  await saveSettings({ ...settings, bookingPlatformFeeAmount: "49.95" }, context("ADMIN"));
  assert.ok(calls.some(({ options }) => options.replacements.key === "bookingPlatformFeeAmount" && options.replacements.value === "49.95"));
  assert.ok(calls.some(({ options }) => options.replacements.action === "ADMIN_SETTINGS_UPDATED" &&
    JSON.parse(options.replacements.next).bookingPlatformFeeAmount === 49.95));
  calls.length = 0;
  await saveSettings(settings, context("ADMIN"));
  assert.ok(!calls.some(({ options }) => options.replacements.key === "bookingPlatformFeeAmount"));
});

function rentalFixture(t) {
  const state = { fee: "49.95", booking: null };
  const location = { line1: "Test venue", city: "Pune", state: "Maharashtra", country: "India", postalCode: "411001" };
  const service = { ServiceId: serviceId, VendorId: vendorId, ServiceName: "Wedding furniture rental",
    ServiceType: "Rental", PricingType: "Fixed", BasePrice: "100", DetailsJson: "{}" };
  const tx = {};
  t.mock.method(sequelize, "transaction", async fn => fn(tx));
  t.mock.method(sequelize, "query", async (sql, options) => {
    const r = options.replacements;
    if (sql.includes("bookingPlatformFeeAmount")) return [{ SettingValue: state.fee }];
    if (sql.includes("FROM dbo.[Events]")) return [{ EventId: eventId, EventDate: "2090-01-01",
      Status: "Planning", GuestCount: 1, LocationJson: JSON.stringify(location) }];
    if (sql.startsWith("SELECT s.*")) return [service];
    if (sql.startsWith("SELECT s.DetailsJson,s.MinimumGuests")) return [{ DetailsJson: "{}" }];
    if (sql.includes("AS accessStatus")) return [{ accessStatus: "Approved", VerificationStatus: "Approved", IsActive: true, userActive: true, IsEmailVerified: true }];
    if (sql === "EXEC dbo.AllocateBookingNumber") return [{ number: "MNBK2600042" }];
    if (sql.startsWith("INSERT INTO dbo.[Booking]")) state.booking = insertedRow(sql, r);
    return [];
  });
  return { state, tx };
}

test("rental previews include a single fee, persist it on submission and reject stale fees", async t => {
  const { state } = rentalFixture(t);
  const input = { eventId, serviceId, quantity: 3 };
  const preview = await previewBooking(input, context("CUSTOMER"));
  assert.equal(preview.subtotal, 300);
  assert.equal(preview.platformFee, 49.95);
  assert.equal(preview.total, 349.95);
  state.fee = "60";
  await assert.rejects(() => book({ ...input, reviewToken: preview.reviewToken }, context("CUSTOMER")), /Review the booking again/);
  assert.equal(state.booking, null);
  state.fee = "49.95";
  await book({ ...input, reviewToken: preview.reviewToken }, context("CUSTOMER"));
  assert.equal(state.booking.PlatformFee, 49.95);
  const snapshot = JSON.parse(state.booking.PriceSnapshotJson);
  assert.equal(snapshot.platformFee, 49.95);
  assert.equal(snapshot.total, 349.95);
  state.fee = "100";
  assert.equal(state.booking.PlatformFee, 49.95);
});

test("booking creation preserves the reviewed fee in its price snapshot", async t => {
  const { state, tx } = rentalFixture(t);
  state.fee = "100";
  await createBooking({ EventId: null, EventDate: "2090-01-01", GuestCount: 1 }, vendorId,
    [{ ServiceId: serviceId, ItemName: "Rental", Quantity: 2, UnitPrice: 10.01, TaxAmount: 3.60 }],
    context("CUSTOMER"), tx, { source: "Commerce", platformFee: 25.05, advance: 10 });
  assert.equal(state.booking.PlatformFee, 25.05);
  assert.equal(state.booking.AdvanceAmount, 10);
  assert.equal(JSON.parse(state.booking.PriceSnapshotJson).total, 48.67);
});

test("purchase cart totals exclude platform fees even when the booking fee is configured", async t => {
  const statements = [];
  t.mock.method(sequelize, "transaction", async fn => fn({}));
  t.mock.method(sequelize, "query", async sql => {
    statements.push(sql);
    if (sql.includes("bookingPlatformFeeAmount")) return [{ SettingValue: "500" }];
    if (sql.startsWith("SELECT CartId")) return [{ CartId: randomUUID() }];
    if (sql.startsWith("SELECT i.Quantity")) return [{ ServiceId: serviceId, Quantity: 2 }];
    if (sql.startsWith("SELECT p.*")) return [{ ProductId: serviceId, ServiceId: serviceId, UnitPrice: 100,
      Stock: 10, TaxRate: 18, ShippingAmount: 20, DetailsJson: JSON.stringify({ offer: { type: "Both",
        sell: { price: 100, minimum: 1, maximum: 10, available: true } } }) }];
    if (sql.startsWith("SELECT COALESCE(SUM")) return [{ quantity: 0 }];
    return [];
  });
  const result = await cart(context("CUSTOMER"));
  assert.equal(result.subtotal, 200);
  assert.equal(result.total, 256);
  assert.equal(result.platformFee, undefined);
  assert.ok(!statements.some(sql => sql.includes("bookingPlatformFeeAmount")));
});
