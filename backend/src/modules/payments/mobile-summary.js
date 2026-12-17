import { z } from "zod";
import { scope, owned, repo, fail } from "../customers/workspace.common.js";
import { payableMinor, configured } from "../customers/workspace.payments.js";
import {
  financialRows,
  financialSummary,
  minor,
} from "../admin/booking-finance.js";

// Presentation projection only. Checkout revalidates all rules under its existing locks.
export function installmentOptions(booking) {
  const options = [];
  for (const mode of ["advance", "10", "25", "50", "75", "100", "balance"]) {
    try {
      options.push({ mode, amountMinor: payableMinor(booking, mode) });
    } catch (error) {
      if (![400, 409].includes(error.status)) throw error;
    }
  }
  return options;
}
export async function paymentSummary(kind, id, ctx) {
  const { id: customer } = scope(ctx);
  z.enum(["booking", "order"]).parse(kind);
  z.guid().parse(id);
  if (kind === "order") {
    const [o] = await repo.select(
      "SELECT OrderId,OrderNumber,TotalAmount,TaxAmount,DiscountAmount,ShippingAmount,PaymentStatus,OrderStatus,StockReserved FROM dbo.Orders WHERE OrderId=:id AND CustomerId=:customer",
      { id, customer },
    );
    if (!o) fail("Order not found.", 404);
    const [p] = await repo.select(
      "SELECT GatewayOrderId AS reference,Status AS status,AmountMinor AS amountMinor FROM dbo.ProductPaymentOrders WHERE OrderId=:id",
      { id },
    );
    const eligible =
      configured() &&
      !!o.StockReserved &&
      o.PaymentStatus !== "Paid" &&
      o.OrderStatus !== "Cancelled";
    return {
      kind,
      id,
      number: o.OrderNumber,
      total: o.TotalAmount,
      tax: o.TaxAmount,
      discount: o.DiscountAmount,
      charges: o.ShippingAmount,
      paid: o.PaymentStatus === "Paid" ? o.TotalAmount : "0.00",
      remaining: o.PaymentStatus === "Paid" ? "0.00" : o.TotalAmount,
      paymentStatus: o.PaymentStatus,
      status: o.OrderStatus,
      currency: "INR",
      enabled: eligible,
      options: eligible
        ? [{ mode: "balance", amountMinor: minor(o.TotalAmount) }]
        : [],
      orders: p ? [p] : [],
      customAllowed: false,
    };
  }
  const b = await owned("bookings", id, customer, undefined, false);
  const ledger = await financialRows(id);
  const finance = financialSummary(b, ledger);
  const captured = ledger.payments
    .filter(
      (p) =>
        ["Success", "Refunded"].includes(p.PaymentStatus) &&
        p.Currency === "INR",
    )
    .reduce((n, p) => n + minor(p.Amount), 0);
  const enabled =
    configured() &&
    captured === minor(b.PaidAmount) &&
    !ledger.refunds.some((r) =>
      ["Pending", "Processing"].includes(r.RefundStatus),
    );
  const options = enabled ? installmentOptions(b) : [];
  const orders = await repo.select(
    "SELECT GatewayOrderId AS reference,Status AS status,AmountMinor AS amountMinor FROM dbo.CustomerPaymentOrders WHERE BookingId=:id ORDER BY CreatedAt DESC,OrderId",
    { id },
  );
  const [parties] = await repo.select(
    "SELECT v.BusinessName AS vendor,CONCAT(u.FirstName,' ',u.LastName) AS customer FROM dbo.Booking b JOIN dbo.Vendors v ON v.VendorId=b.VendorId JOIN dbo.Users u ON u.UserId=b.CustomerId WHERE b.BookingId=:id AND b.CustomerId=:customer",
    { id, customer },
  );
  return {
    kind,
    id,
    number: b.BookingNumber,
    total: b.TotalAmount,
    tax: b.TaxAmount,
    discount: b.DiscountAmount,
    charges: b.PlatformFee,
    vendor: parties?.vendor,
    customer: parties?.customer,
    paid: b.PaidAmount,
    advance: b.AdvanceAmount,
    remaining: b.RemainingAmount,
    paymentStatus: b.PaymentStatus,
    status: b.BookingStatus,
    currency: "INR",
    enabled: options.length > 0,
    options,
    customAllowed: options.length > 0,
    minimumMinor: 100,
    maximumMinor: minor(b.RemainingAmount),
    orders,
    refund: {
      eligible: finance.canRefund,
      amount: finance.refundEligible,
      reason: finance.refundBlockedReason,
      policy: finance.policy,
      terms: finance.policyTerms,
    },
  };
}
