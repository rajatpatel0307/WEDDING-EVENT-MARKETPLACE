import * as shopping from "../shopping/shopping.service.js";
import { orderInvoice } from "../shopping/order-invoice.js";
import { bookingCheckout } from "../shopping/booking-checkout.js";
import { customerOrdersPage, checkoutOutcome } from "../shopping/customer-checkout-read.js";
import * as locations from "../addresses/locations.service.js";
import { z } from "zod";
import { Router, json } from "express";
import { rateLimit } from "express-rate-limit";
import { isAllowedOrigin } from "../../config/environment.js";
import { authenticate } from "../auth/token.service.js";
import { requireRole } from "../../middleware/auth.middleware.js";
import * as w from "./workspace.service.js";
import * as d from "./workspace.discovery.js";
import * as o from "./workspace.operations.js";
import * as m from "./workspace.messaging.js";
import * as p from "./workspace.payments.js";
import * as finance from "../payments/customer-finance.js";
import { paymentSummary } from "../payments/mobile-summary.js";
import { paymentReceiptPdf } from "../payments/payment-receipt.js";
import * as lifecycle from "../bookings/bookings.service.js";

import { communicationCounts } from "../notifications/communications.service.js";
export function createCustomerRouter({
  authenticateRequest = authenticate,
} = {}) {
  const r = Router();
  r.use(
    rateLimit({
      windowMs: 60000,
      limit: 180,
      standardHeaders: "draft-8",
      legacyHeaders: false,
    }),
  );
  r.use(async (req, res, next) => {
    try {
      req.ctx = { req, res, auth: await authenticateRequest(req) };
      requireRole(req.ctx, "CUSTOMER");
      if (
        !["GET", "HEAD"].includes(req.method) &&
        (!isAllowedOrigin(req.get("origin")) ||
          req.get("x-customer-request") !== "1")
      )
        return res
          .status(403)
          .json({ success: false, message: "Request origin is not allowed." });
      res.set("Cache-Control", "no-store");
      next();
    } catch (e) {
      next(e);
    }
  });
  r.use(json({ limit: "8mb" }));
  r.use(
    ["/payments", "/refund-requests", "/bookings/:id/payment-refresh"],
    rateLimit({
      windowMs: 60000,
      limit: 60,
      standardHeaders: "draft-8",
      legacyHeaders: false,
    }),
  );
  const get = (path, fn) =>
    r.get(path, async (req, res) =>
      res.json({ success: true, data: await fn(req) }),
    );
  const mut = (method, path, fn) =>
    r[method](path, async (req, res) =>
      res.json({ success: true, ...(await fn(req)) }),
    );
  mut("post", "/booking-checkout/preview", q => bookingCheckout(q.body,q.ctx));
  mut("post", "/booking-checkout", q => bookingCheckout(q.body,q.ctx,true));
  get("/cart", q => shopping.cart(q.ctx));
  mut("put", "/cart/items", q => shopping.setCartItem(q.body,q.ctx));
  mut("delete", "/cart/items/:id", q => shopping.removeCartItem(q.params.id,q.ctx));
  mut("post", "/cart/preview", q => shopping.purchasePreview(q.body,q.ctx));
  mut("post", "/orders", q => shopping.purchase(q.body,q.ctx));
  get("/orders", q => Object.keys(q.query).length ? customerOrdersPage(q.query, q.ctx) : shopping.orders(q.ctx));
  get("/checkout-outcomes/:kind/:key", q => checkoutOutcome(q.params.kind, q.params.key, q.ctx));
  get("/orders/:id", q => shopping.orderDetails(q.params.id,q.ctx));
  r.get("/orders/:id/invoice", async (q, res) => {
    const file = await orderInvoice(q.params.id, q.ctx);
    res.set({
      "Content-Type": "application/pdf",
      "Content-Disposition": `attachment; filename="${file.name}"`,
      "Access-Control-Expose-Headers": "Content-Disposition",
      "X-Content-Type-Options": "nosniff",
    });
    res.send(file.buffer);
  });
  mut("post", "/orders/:id/payment-order", q => shopping.paymentOrder(q.params.id,q.ctx));
  mut("post", "/orders/:id/payment-refresh", q => shopping.refreshPurchase(q.params.id,q.ctx));
  mut("post", "/order-payments/verify", q => shopping.verifyPurchase(q.body,q.ctx));
  get("/communications/counts", (q) => communicationCounts(q.ctx));
  get("/dashboard", (q) => w.dashboard(q.ctx));
  get("/catalog", (q) => d.catalog(q.ctx));
  get("/discover", (q) => d.discover(q.query, q.ctx));
  get("/services/:id", (q) =>
    d.serviceDetails(q.params.id, q.ctx, true, q.query),
  );
  get("/vendors/:id", (q) => d.vendorDetails(q.params.id, q.ctx));
  get("/records/:section", (q) => w.records(q.params.section, q.query, q.ctx));
  get("/wishlist", (q) => d.wishlist(q.ctx));
  mut("post", "/wishlist", (q) => d.saveWishlist(q.body, q.ctx));
  mut("delete", "/wishlist/:id", (q) => d.removeWishlist(q.params.id, q.ctx));
  get("/events/:id", (q) => w.eventDetails(q.params.id, q.ctx, q.query));
  mut("post", "/events/:id/archive", (q) => w.archiveEvent(q.params.id, q.ctx));
  r.get("/events/:id/guests/export", async (q, res) => {
    res.set({
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": 'attachment; filename="event-guests.csv"',
    });
    res.send(await w.exportGuests(q.params.id, q.ctx));
  });
  get("/payments/config", () => ({
    enabled: p.configured(),
    gateway: "Razorpay",
    currency: "INR",
  }));
  get("/payments/:id", (q) => w.transactionDetails(q.params.id, q.ctx));
  get("/payment-summary/:kind/:id", q => paymentSummary(q.params.kind, q.params.id, q.ctx));
  r.get("/payments/:id/receipt.pdf", async (q, res) => {
    const bytes = await paymentReceiptPdf(q.params.id, q.ctx);
    res.set({ "Content-Type": "application/pdf", "Content-Disposition": 'attachment; filename="payment-receipt.pdf"', "X-Content-Type-Options": "nosniff" });
    res.send(bytes);
  });
  r.get("/payments/:id/receipt", async (q, res) => {
    res.set({
      "Content-Type": "text/plain; charset=utf-8",
      "Content-Disposition": 'attachment; filename="payment-receipt.txt"',
    });
    res.send(await finance.receipt(q.params.id, q.ctx));
  });
  get("/bookings/:id/refund-eligibility", (q) =>
    finance.refundEligibility(q.params.id, q.ctx),
  );
  get("/bookings/:id/payment-status", (q) =>
    finance.status(q.params.id, q.ctx),
  );
  mut("post", "/bookings/:id/payment-refresh", (q) =>
    finance.status(q.params.id, q.ctx, true),
  );
  get("/refund-requests", (q) => finance.refunds(q.query, q.ctx));
  mut("post", "/refund-requests", (q) => finance.requestRefund(q.body, q.ctx));
  mut("post", "/events", (q) => w.saveEvent(null, q.body, q.ctx));
  mut("put", "/events/:id", (q) => w.saveEvent(q.params.id, q.body, q.ctx));
  mut("post", "/events/:id/guests", (q) =>
    w.guest(q.params.id, null, q.body, q.ctx),
  );
  mut("put", "/events/:id/guests/:guest", (q) =>
    w.guest(q.params.id, q.params.guest, q.body, q.ctx),
  );
  mut("delete", "/events/:id/guests/:guest", (q) =>
    w.guest(q.params.id, q.params.guest, {}, q.ctx, true),
  );
  get("/profile", (q) => w.profile(q.ctx));
  mut("put", "/profile", (q) => w.saveProfile(q.body, q.ctx));
  get("/addresses", (q) => w.records("addresses", q.query, q.ctx));
  get("/addresses/:id", async (q) =>
    (await import("./workspace.common.js")).owned(
      "addresses",
      q.params.id,
      q.ctx.auth.user.id,
      undefined,
      false,
    ),
  );
  mut("patch", "/addresses/:id/default", async (q) => {
    z.object({}).strict().parse(q.body);
    const { scope, repo, owned, audit } = await import("./workspace.common.js");
    const { id } = scope(q.ctx);
    return repo.transaction(async (tx) => {
      await repo.select(
        "SELECT UserId FROM dbo.Users WITH(UPDLOCK,HOLDLOCK) WHERE UserId=:id",
        { id },
        tx,
      );
      await owned("addresses", q.params.id, id, tx);
      await repo.select(
        "UPDATE dbo.Addresses SET IsDefault=0,UpdatedAt=SYSUTCDATETIME() WHERE UserId=:id",
        { id },
        tx,
      );
      await repo.select(
        "UPDATE dbo.Addresses SET IsDefault=1,UpdatedAt=SYSUTCDATETIME() WHERE UserId=:id AND AddressId=:address",
        { id, address: q.params.id },
        tx,
      );
      await audit(
        q.ctx,
        "DEFAULT_ADDRESS_CHANGED",
        "Addresses",
        q.params.id,
        null,
        null,
        tx,
      );
      return { message: "Default address updated." };
    });
  });
  get("/events/:id/location", (q) =>
    locations.eventLocation(q.params.id, q.ctx),
  );
  mut("post", "/events/:id/location", (q) =>
    locations.saveEventLocation(q.params.id, q.body, q.ctx),
  );
  mut("put", "/events/:id/location", (q) =>
    locations.saveEventLocation(q.params.id, q.body, q.ctx),
  );
  mut("delete", "/events/:id/location", (q) =>
    locations.saveEventLocation(q.params.id, {}, q.ctx, true),
  );
  get("/wishlist/counts", async (q) => {
    const rows = await d.wishlist(q.ctx);
    return {
      vendors: rows.filter((r) => r.type === "Vendor").length,
      services: rows.filter((r) => r.type === "Service").length,
      packages: rows.filter((r) => r.type === "Package").length,
      total: rows.length,
    };
  });
  mut("post", "/addresses", (q) => w.saveAddress(null, q.body, q.ctx));
  mut("put", "/addresses/:id", (q) =>
    w.saveAddress(q.params.id, q.body, q.ctx),
  );
  mut("delete", "/addresses/:id", (q) =>
    w.saveAddress(q.params.id, {}, q.ctx, true),
  );
  mut("patch", "/notifications/:id/read", (q) =>
    w.readNotification(q.params.id, q.ctx),
  );
  const bookingLimit = rateLimit({
    windowMs: 60000,
    limit: 20,
    standardHeaders: "draft-8",
    legacyHeaders: false,
  });
  r.use("/bookings", (req, res, next) =>
    ["GET", "HEAD"].includes(req.method)
      ? next()
      : bookingLimit(req, res, next),
  );
  mut("post", "/bookings/preview", (q) => o.previewBooking(q.body, q.ctx));
  mut("post", "/bookings", (q) => o.book(q.body, q.ctx));
  get("/bookings/:id", (q) => o.bookingDetails(q.params.id, q.ctx));
  mut("post", "/bookings/:id/change-requests", (q) =>
    lifecycle.requestChange(q.params.id, q.body, q.ctx),
  );
  mut("patch", "/bookings/:id/items/:item", (q) =>
    lifecycle.editOptionalItem(q.params.id, q.params.item, q.body, q.ctx),
  );
  mut("delete", "/bookings/:id/items/:item", (q) =>
    lifecycle.editOptionalItem(q.params.id, q.params.item, q.body, q.ctx, true),
  );
  mut("post", "/reviews", (q) => o.review(q.body, q.ctx));
  mut("post", "/bookings/:id/payment-order", (q) =>
    p.createOrder(q.params.id, q.ctx, q.body),
  );
  mut("post", "/payments/verify", (q) => p.verifyPayment(q.body, q.ctx));
  get("/conversations", (q) => m.conversations(q.ctx));
  mut("post", "/conversations", (q) => m.startConversation(q.body, q.ctx));
  get("/conversations/:id/messages", (q) =>
    m.chat(q.params.id, q.query, q.ctx),
  );
  mut("post", "/conversations/:id/messages", (q) =>
    m.sendMessage(q.params.id, q.body, q.ctx),
  );
  mut("patch", "/conversations/:id/read", (q) =>
    m.readChat(q.params.id, q.ctx),
  );
  mut("post", "/conversations/:id/attachments", (q) =>
    m.attachmentUpload(q.params.id, q.body, q.ctx),
  );
  r.get("/conversations/:id/messages/:message/file", async (q, res) => {
    const f = await m.attachmentFile(q.params.id, q.params.message, q.ctx);
    res.set({
      "Content-Type": f.mimeType,
      "Content-Disposition": `attachment; filename="${f.name.replace(/[^a-zA-Z0-9._-]/g, "_")}"`,
    });
    res.send(Buffer.from(f.base64, "base64"));
  });
  r.use((e, req, res, next) => {
    if (res.headersSent) return next(e);
    const code = e.extensions?.code,
      status =
        code === "UNAUTHENTICATED"
          ? 401
          : code === "FORBIDDEN"
            ? 403
            : e.name === "ZodError" || code === "UPLOAD_FAILED"
              ? 400
              : e.name === "SequelizeUniqueConstraintError"
                ? 409
                : e.status || 500;
    res.status(status).json({
      success: false,
      message:
        status === 500
          ? "Customer workspace is temporarily unavailable. Please try again."
          : e.name === "ZodError"
            ? e.issues.map((i) => `${i.path.join(".")}: ${i.message}`).join(" ")
            : status === 409 && e.name === "SequelizeUniqueConstraintError"
              ? "This action has already been completed. Refresh the page."
              : e.message,
      data: null,
    });
  });
  return r;
}
export default createCustomerRouter();
