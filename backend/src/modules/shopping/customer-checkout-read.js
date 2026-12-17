import { z } from "zod";
import { scope, repo } from "../customers/workspace.common.js";
import { listOrders } from "./order-management.js";

// Existing /orders without query retains its array response. Mobile and other
// clients may opt into the established paginated order projection.
export const customerOrdersPage = (query, ctx) => listOrders(query, ctx, "Customer");

export async function checkoutOutcome(kind, key, ctx) {
  const { id } = scope(ctx);
  z.enum(["booking", "order"]).parse(kind);
  z.guid().parse(key);
  const [record] = await repo.select(kind === "booking"
    ? "SELECT BookingId AS id,BookingNumber AS number,BookingStatus AS status,PaymentStatus AS paymentStatus FROM dbo.Booking WHERE CustomerId=:id AND CommerceCheckoutKey=:key"
    : "SELECT OrderId AS id,OrderNumber AS number,OrderStatus AS status,PaymentStatus AS paymentStatus FROM dbo.Orders WHERE CustomerId=:id AND CheckoutKey=:key",
  { id, key });
  return record ? { found: true, ...record } : { found: false };
}
