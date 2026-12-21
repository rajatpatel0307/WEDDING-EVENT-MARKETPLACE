import { recordReservations } from "../shopping/booking-capacity.js";
import { assertAccess } from "../vendors/access.service.js";
import { validateCoverage } from "../addresses/locations.service.js";
import {
  capturePolicy,
  milestone as bookingMilestone,
} from "../admin/booking-finance.js";

import { randomUUID, createHash } from "node:crypto";
import { bookingInput } from "../bookings/bookings.validation.js";
import { allocateBookingNumber } from "../bookings/booking-numbers.js";
import { bookingPlatformFee } from "../bookings/platform-fee.js";
import { assertReservation, dayOf } from "../bookings/reservations.js";
import { details as lifecycleDetails } from "../bookings/bookings.service.js";
import { recordServiceMetric } from "../vendors/service-metrics.js";
import { calculatePriceBreakdown } from "../vendors/service-management.validation.js";
import { z } from "zod";
import {
  scope,
  repo,
  owned,
  fail,
  audit,
  insert,
  notifyBusiness,
  eligibleVendor,
} from "./workspace.common.js";
export async function availableService(serviceId, packageId, tx) {
  z.guid().parse(serviceId);
  if (packageId) z.guid().parse(packageId);
  const [s] = await repo.select(
    `SELECT s.*,v.BusinessName FROM dbo.Services s ${tx ? "WITH(UPDLOCK,HOLDLOCK)" : ""} JOIN dbo.Vendors v ON v.VendorId=s.VendorId JOIN dbo.Users u ON u.UserId=v.UserId JOIN dbo.Categories c ON c.CategoryId=s.CategoryId WHERE s.ServiceId=:serviceId AND c.IsActive=1 AND s.IsActive=1 AND s.ApprovalStatus='Approved' AND ${eligibleVendor}`,
    { serviceId },
    tx,
  );
  if (!s) fail("Service unavailable. Choose another service.", 409);
  let pack;
  if (packageId) {
    [pack] = await repo.select(
      "SELECT * FROM dbo.ServicePackages WHERE PackageId=:packageId AND ServiceId=:serviceId AND IsActive=1",
      { packageId, serviceId },
      tx,
    );
    if (!pack) fail("Package unavailable.", 409);
  }
  return { s, pack };
}
async function futureEvent(eventId, id, tx) {
  const e = await owned("events", eventId, id, tx);
  if (
    !["Planning", "Confirmed"].includes(e.Status) ||
    dayOf(e.EventDate) <
      new Date().toLocaleDateString("en-CA", { timeZone: "Asia/Kolkata" })
  )
    fail("Select an upcoming active event.", 409);
  return e;
}
async function checkDate(vendorId, event, services, tx) {
  return assertReservation(vendorId, event, services, tx);
}
export async function createBooking(
  event,
  vendorId,
  items,
  ctx,
  tx,
  snapshot = null,
) {
  const { id } = scope(ctx);
  await assertAccess(vendorId, "booking", tx);
  await checkDate(
    vendorId,
    event,
    items.map((i) => i.ServiceId),
    tx,
  );
  if (!event.LocationJson && snapshot?.source !== "Commerce")
    fail("Add a full event location before booking.", 409);
  const destination = JSON.parse(event.LocationJson || "null");
  for (const serviceId of snapshot?.source === "Commerce" ? [] : new Set(items.map((i) => i.ServiceId))) {
    const [row] = await repo.select(
      "SELECT DetailsJson FROM dbo.Services WHERE ServiceId=:serviceId",
      { serviceId },
      tx,
    );
    const coverage = JSON.parse(row?.DetailsJson || "{}").location;
    if (coverage?.active === false)
      fail("This service location is inactive.", 409);
    validateCoverage(
      coverage
        ? {
            ...coverage,
            mode: snapshot?.location?.service?.mode || coverage.mode,
          }
        : null,
      destination,
      items
        .filter((i) => i.ServiceId === serviceId)
        .reduce(
          (n, i) =>
            n +
            Number(i.UnitPrice) * Number(i.Quantity) -
            Number(i.DiscountAmount || 0),
          0,
        ),
    );
  }
  const bookingId = randomUUID();
  const platformFee = snapshot?.platformFee ?? (await bookingPlatformFee(tx));
  const itemTotal = items.reduce(
    (n, i) =>
      n +
      Number(i.Quantity) * Number(i.UnitPrice) -
      Number(i.DiscountAmount || 0) +
      Number(i.TaxAmount || 0),
    0,
  );
  const total =
    (Math.round(itemTotal * 100) + Math.round(platformFee * 100)) / 100;
  if (!Number.isFinite(total) || itemTotal <= 0 || total > 1e8)
    fail("This booking requires a valid catalog price.");
  const number = await allocateBookingNumber(tx);
  await insert(
    "Booking",
    "BookingId",
    {
      BookingId: bookingId,
      BookingNumber: number,
      EventId: event.EventId,
      CustomerId: id,
      VendorId: vendorId,
      BookingDate: event.EventDate,
      SubTotal: items.reduce(
        (n, i) => n + Number(i.Quantity) * Number(i.UnitPrice),
        0,
      ),
      DiscountAmount: items.reduce(
        (n, i) => n + Number(i.DiscountAmount || 0),
        0,
      ),
      TaxAmount: items.reduce((n, i) => n + Number(i.TaxAmount || 0), 0),
      PlatformFee: platformFee,
      AdvanceAmount: snapshot?.advance || 0,
      PaidAmount: 0,
      BookingStatus: "Pending",
      PaymentStatus: "Pending",
      EventSnapshotJson: JSON.stringify({
        name: event.EventName,
        type: event.EventType,
        city: event.City,
        state: event.State,
        guests: event.GuestCount,
        requirements: snapshot?.requirements || event.Description || "",
        location: event.LocationJson ? JSON.parse(event.LocationJson) : null,
        serviceLocation: snapshot?.location?.service || null,
        billingAddress: snapshot?.billingAddress || null,
      }),
      StartTime: event.StartTime,
      EndTime: event.EndTime,
      PriceSnapshotJson: JSON.stringify({
        ...(snapshot || { source: "Booking" }),
        platformFee,
        total,
      }),
      CustomerNotes: snapshot?.requirements || null,
    },
    tx,
  );
  for (const i of items)
    await insert(
      "BookingItems",
      "BookingItemId",
      {
        BookingId: bookingId,
        ServiceId: i.ServiceId,
        PackageId: i.PackageId || null,
        ItemName: i.ItemName,
        Quantity: i.Quantity,
        UnitPrice: i.UnitPrice,
        DiscountAmount: i.DiscountAmount || 0,
        TaxAmount: i.TaxAmount || 0,
        ServiceItemId: i.ServiceItemId || null,
        DescriptionSnapshot: i.DescriptionSnapshot || null,
      },
      tx,
    );
  await recordReservations(bookingId, items, event, tx);
  await insert(
    "BookingStatusHistory",
    "BookingStatusHistoryId",
    {
      BookingId: bookingId,
      OldStatus: null,
      NewStatus: "Pending",
      ChangedBy: id,
      Remarks: "Customer requested a booking.",
      PublicNote: "Customer requested a booking.",
      ActorRole: "Customer",
      ActionType: "Created",
    },
    tx,
  );
  const notificationBooking = {
    BookingId: bookingId,
    CustomerId: id,
    VendorId: vendorId,
  };
  await capturePolicy(notificationBooking, tx);
  await bookingMilestone(
    notificationBooking,
    "created",
    "Booking created",
    `${number} has been created and is awaiting vendor acceptance.`,
    tx,
  );
  await audit(
    ctx,
    "BOOKING_CREATED",
    "Booking",
    bookingId,
    null,
    { number, total },
    tx,
  );
  return {
    id: bookingId,
    number,
    bookingStatus: "Pending",
    paymentStatus: "Pending",
    message: "Booking requested. Your vendor will confirm availability.",
  };
}
async function prepareBooking(input, ctx, tx) {
  const { id } = scope(ctx),
    b = bookingInput.parse(input);
  const event = await futureEvent(b.eventId, id, tx),
    { s, pack } = await availableService(b.serviceId, b.packageId, tx);
  if (!pack && s.PricingType === "CustomQuote")
    fail("This service does not have a bookable catalog price. Contact the vendor.");
  const document = s.DetailsJson ? JSON.parse(s.DetailsJson) : null;
  if (document?.offer) fail("Use the dedicated booking checkout for this listing.", 409);
  const flexible = !pack && !!document?.pricing;
  const quantity =
    !pack && s.PricingType === "PerPerson"
      ? Number(event.GuestCount)
      : b.quantity;
  const breakdown = flexible
    ? calculatePriceBreakdown(
        document.pricing,
        quantity,
        dayOf(event.EventDate),
      )
    : null;
  const price = flexible
    ? breakdown.total
    : Number(pack ? pack.FinalPrice : s.BasePrice);
  if (!Number.isFinite(price) || price <= 0)
    fail("A published price is required before this service can be booked.");
  const guests = Number(event.GuestCount);
  if (
    (pack?.MinimumGuests || s.MinimumGuests) > guests ||
    ((pack?.MaximumGuests || s.MaximumGuests) &&
      guests > (pack?.MaximumGuests || s.MaximumGuests))
  )
    fail("Your guest count is outside this service or package guest range.");
  const [existing] = await repo.select(
    "SELECT TOP(1) b.BookingId FROM dbo.Booking b JOIN dbo.BookingItems i ON i.BookingId=b.BookingId WHERE b.CustomerId=:id AND b.EventId=:event AND i.ServiceId=:service AND b.BookingStatus NOT IN('Cancelled','Rejected','Refunded')",
    { id, event: b.eventId, service: b.serviceId },
    tx,
  );
  if (existing)
    fail("You already have a booking for this service and event.", 409);
  const items = [
    {
      ServiceId: s.ServiceId,
      PackageId: pack?.PackageId,
      ItemName: flexible
        ? `${s.ServiceName.slice(0, 160)} (${quantity} ${document.pricing.unit})`
        : pack?.PackageName || s.ServiceName,
      Quantity: flexible ? 1 : quantity,
      UnitPrice: breakdown ? breakdown.subtotal + breakdown.charges : price,
      DiscountAmount: breakdown?.discount || 0,
      TaxAmount: breakdown?.tax || 0,
      DescriptionSnapshot: JSON.stringify({
        description: document?.description || "",
        package: pack || null,
        inclusions: pack
          ? await repo.select(
              "SELECT ItemName AS name,Description AS description,Quantity AS quantity,Unit AS unit FROM dbo.PackageItems WHERE PackageId=:id ORDER BY SortOrder,PackageItemId",
              { id: pack.PackageId },
              tx,
            )
          : [],
      }),
    },
  ];
  let coupon = null;
  if (b.coupon) {
    const [c] = await repo.select(
      "SELECT * FROM dbo.Coupons WITH(UPDLOCK,HOLDLOCK) WHERE CouponCode=:code AND (VendorId IS NULL OR VendorId=:vendor) AND IsActive=1 AND StartDate<=SYSUTCDATETIME() AND EndDate>=SYSUTCDATETIME() AND (UsageLimit IS NULL OR UsedCount<UsageLimit)",
      { code: b.coupon.toUpperCase(), vendor: s.VendorId },
      tx,
    );
    if (!c)
      fail("Coupon is invalid, expired or has reached its usage limit.", 409);
    const base =
      Math.round(items[0].Quantity * items[0].UnitPrice * 100) -
      Math.round((items[0].DiscountAmount || 0) * 100);
    if (base < Math.round(Number(c.MinimumBookingAmount || 0) * 100))
      fail("The base service or package does not meet the coupon minimum.");
    const proposed =
      c.DiscountType === "Percentage"
        ? Math.round((base * Math.round(Number(c.DiscountValue) * 100)) / 10000)
        : Math.round(Number(c.DiscountValue) * 100);
    const reduction = Math.max(
      0,
      Math.min(
        base,
        proposed,
        c.MaximumDiscountAmount === null
          ? base
          : Math.round(Number(c.MaximumDiscountAmount) * 100),
      ),
    );
    if (reduction <= 0) fail("This coupon has no applicable discount.");
    items[0].DiscountAmount =
      (Math.round((items[0].DiscountAmount || 0) * 100) + reduction) / 100;
    if (breakdown)
      items[0].TaxAmount =
        Math.round(
          ((base - reduction) *
            Math.round(Number(document.pricing.taxRate || 0) * 100)) /
            10000,
        ) / 100;
    coupon = { id: c.CouponId, code: c.CouponCode, amount: reduction / 100 };
  }
  const optionalItems = b.items.length
    ? await repo.select(
        "SELECT * FROM dbo.ServiceItems WITH(UPDLOCK,HOLDLOCK) WHERE ServiceItemId IN(:ids) AND ServiceId=:service AND IsIncluded=0",
        { ids: b.items.map((i) => i.id), service: s.ServiceId },
        tx,
      )
    : [];
  for (const selected of b.items) {
    const item = optionalItems.find(
      (i) => Number(i.ServiceItemId) === selected.id,
    );
    if (
      !item ||
      !Number.isFinite(Number(item.UnitPrice)) ||
      Number(item.UnitPrice) <= 0
    )
      fail("An optional item is unavailable.", 409);
    items.push({
      ServiceId: s.ServiceId,
      ServiceItemId: item.ServiceItemId,
      ItemName: item.ItemName,
      DescriptionSnapshot: item.Description,
      Quantity: selected.quantity,
      UnitPrice: Number(item.UnitPrice),
    });
  }
  const eventLocation = event.LocationJson
    ? JSON.parse(event.LocationJson)
    : null;
  const configuredLocation = document?.location || null;
  const selectedMode =
    b.locationMode ||
    (configuredLocation?.mode === "Vendor location"
      ? "Vendor location"
      : "Customer location");
  if (
    configuredLocation?.mode &&
    !["Both", "Service area", selectedMode].includes(configuredLocation.mode)
  )
    fail("This delivery mode is not supported by the service.", 409);
  if (
    configuredLocation?.mode === "Service area" &&
    selectedMode === "Vendor location"
  )
    fail("This service is delivered at your location.", 409);
  let selectedBusinessLocation = null;
  if (b.vendorLocationId) {
    const [row] = await repo.select(
      "SELECT VendorLocationId,AddressLine1,AddressLine2,City,State,Country,PostalCode,Latitude,Longitude FROM dbo.VendorLocations WHERE VendorLocationId=:location AND VendorId=:vendor AND IsActive=1",
      { location: b.vendorLocationId, vendor: s.VendorId },
      tx,
    );
    if (
      !row ||
      !configuredLocation?.vendorLocationIds?.some(
        (id) => id.toLowerCase() === b.vendorLocationId.toLowerCase(),
      )
    )
      fail("Choose an assigned active business location.", 409);
    selectedBusinessLocation = row;
  }
  if (
    selectedMode === "Vendor location" &&
    configuredLocation?.vendorLocationIds?.length &&
    !selectedBusinessLocation
  )
    fail("Choose a business location for this service.", 409);
  const serviceLocation = configuredLocation
    ? { ...configuredLocation, mode: selectedMode, selectedBusinessLocation }
    : null;
  if (serviceLocation?.active === false)
    fail("This service location is inactive.", 409);
  if (!eventLocation)
    fail("Add a full event location before requesting a booking.", 409);
  const delivery = validateCoverage(
    serviceLocation,
    eventLocation,
    items.reduce(
      (n, i) =>
        n +
        Number(i.UnitPrice) * Number(i.Quantity) -
        Number(i.DiscountAmount || 0),
      0,
    ),
  );
  if (serviceLocation?.vendorLocationIds?.length) {
    const valid = await repo.select(
      "SELECT VendorLocationId FROM dbo.VendorLocations WHERE VendorId=:vendor AND VendorLocationId IN(:ids) AND IsActive=1",
      { vendor: s.VendorId, ids: serviceLocation.vendorLocationIds },
      tx,
    );
    if (valid.length !== serviceLocation.vendorLocationIds.length)
      fail("A configured service location is unavailable.", 409);
  }
  const travel =
    selectedMode === "Vendor location"
      ? 0
      : Number(
          serviceLocation?.travelCharge ??
            document?.policies?.travelCharges ??
            delivery.travel ??
            0,
        );
  if (travel > 0 && document?.location?.mode !== "Vendor location")
    items.push({
      ServiceId: s.ServiceId,
      ItemName: "Travel / setup charges",
      Quantity: 1,
      UnitPrice: travel,
    });
  await checkDate(s.VendorId, event, [s.ServiceId], tx);
  const subtotal =
    items.reduce(
      (n, i) => n + Math.round(Number(i.Quantity) * Number(i.UnitPrice) * 100),
      0,
    ) / 100;
  const discount =
    items.reduce(
      (n, i) => n + Math.round(Number(i.DiscountAmount || 0) * 100),
      0,
    ) / 100;
  const tax =
    items.reduce((n, i) => n + Math.round(Number(i.TaxAmount || 0) * 100), 0) /
    100;
  const platformFee = await bookingPlatformFee(tx);
  const total =
    (Math.round((subtotal - discount + tax) * 100) + Math.round(platformFee * 100)) / 100;
  if (!Number.isFinite(total) || total <= 0 || total > 1e8)
    fail("Booking total exceeds the supported limits.");
  const percentage = document?.policies?.advanceRequired
    ? Number(document.policies.advancePercentage || 0)
    : 0;
  const billingAddress = b.billingAddressId
    ? await owned("addresses", b.billingAddressId, id, tx)
    : null;
  const snapshot = {
    billingAddress: billingAddress
      ? {
          fullName: billingAddress.FullName,
          phone: billingAddress.Phone,
          line1: billingAddress.AddressLine1,
          line2: billingAddress.AddressLine2,
          city: billingAddress.City,
          state: billingAddress.State,
          country: billingAddress.Country,
          postalCode: billingAddress.PostalCode,
        }
      : null,
    source: "Service",
    location: { event: eventLocation, service: serviceLocation },
    serviceId: s.ServiceId,
    packageId: pack?.PackageId || null,
    pricing: flexible ? document.pricing : null,
    quantity,
    requirements: b.requirements,
    coupon,
    policies: document?.policies || null,
    subtotal,
    discount,
    tax,
    platformFee,
    total,
    advance: Math.round(total * percentage) / 100,
  };
  const reviewToken = createHash("sha256")
    .update(JSON.stringify({ snapshot, event, items }))
    .digest("hex");
  if (b.reviewToken && b.reviewToken !== reviewToken)
    fail("The event, price or terms changed. Review the booking again.", 409);
  return { event, s, items, snapshot, total, reviewToken };
}
export async function previewBooking(input, ctx) {
  scope(ctx);
  return repo.transaction(async (tx) => {
    const p = await prepareBooking(input, ctx, tx);
    return {
      reviewToken: p.reviewToken,
      service: p.s.ServiceName,
      vendor: p.s.BusinessName,
      event: {
        location: p.event.LocationJson
          ? JSON.parse(p.event.LocationJson)
          : null,
        serviceLocation: p.snapshot.location?.service || null,
        billingAddress: p.snapshot.billingAddress,
        name: p.event.EventName,
        date: dayOf(p.event.EventDate),
        city: p.event.City,
        guests: p.event.GuestCount,
      },
      items: p.items.map((i) => ({
        name: i.ItemName,
        quantity: i.Quantity,
        price: Number(i.UnitPrice),
        discount: i.DiscountAmount || 0,
        tax: i.TaxAmount || 0,
        total:
          Math.round(
            (i.Quantity * i.UnitPrice -
              (i.DiscountAmount || 0) +
              (i.TaxAmount || 0)) *
              100,
          ) / 100,
      })),
      subtotal: p.snapshot.subtotal,
      discount: p.snapshot.discount,
      tax: p.snapshot.tax,
      platformFee: p.snapshot.platformFee,
      total: p.total,
      advance: p.snapshot.advance,
      terms: p.snapshot.policies,
    };
  });
}
export async function book(input, ctx) {
  scope(ctx);
  return repo.transaction(async (tx) => {
    const p = await prepareBooking(input, ctx, tx);
    const result = await createBooking(
      p.event,
      p.s.VendorId,
      p.items,
      ctx,
      tx,
      p.snapshot,
    );
    if (p.snapshot.coupon)
      await repo.select(
        "UPDATE dbo.Coupons SET UsedCount=UsedCount+1 WHERE CouponId=:id",
        { id: p.snapshot.coupon.id },
        tx,
      );
    await repo.update(
      { table: "Booking", id: "BookingId" },
      result.id,
      { AdvanceAmount: p.snapshot.advance },
      tx,
    );
    return result;
  });
}
export async function bookingDetails(recordId, ctx) {
  const { id: customerId } = scope(ctx);
  const data = await lifecycleDetails(recordId, ctx, "Customer");
  const reviews = await repo.select(
    `SELECT r.ReviewId AS id,r.BookingItemId AS bookingItemId,r.Rating AS rating,
      r.ReviewTitle AS title,r.ReviewText AS text,r.ModerationStatus AS status,
      r.CreatedAt AS createdAt,r.UpdatedAt AS updatedAt,
      r.ServiceQualityRating AS serviceQualityRating,r.CommunicationRating AS communicationRating,
      r.ValueForMoneyRating AS valueForMoneyRating,r.ProfessionalismRating AS professionalismRating,
      bi.ItemName AS service
      FROM dbo.Reviews r LEFT JOIN dbo.BookingItems bi ON bi.BookingItemId=r.BookingItemId AND bi.BookingId=r.BookingId
      WHERE r.BookingId=:recordId AND r.CustomerId=:customerId AND r.DeletedAt IS NULL
      ORDER BY CASE WHEN r.BookingItemId IS NULL THEN 0 ELSE 1 END,r.CreatedAt,r.ReviewId`,
    { recordId, customerId },
  );
  return { ...data, reviews };
}
export { create as review } from '../reviews/reviews.service.js';
