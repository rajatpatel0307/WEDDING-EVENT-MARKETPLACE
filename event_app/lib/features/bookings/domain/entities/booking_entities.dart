import '../../../../core/utils/money_value.dart';
import '../../../addresses/addresses.dart';
import '../../../events/events.dart';

class BookingSummary {
  const BookingSummary({
    required this.id,
    required this.number,
    required this.status,
    this.paymentStatus = '',
    this.vendor = '',
    this.services = '',
    this.event = '',
    this.eventId,
    this.date,
    this.createdAt,
    this.amount,
    this.paid,
    this.remaining,
  });
  final String id, number, status, paymentStatus, vendor, services, event;
  final String? eventId, date, createdAt;
  final MoneyValue? amount, paid, remaining;
}

class BookingLine {
  const BookingLine({
    required this.id,
    required this.name,
    required this.quantity,
    this.serviceId,
    this.packageId,
    this.price,
    this.total,
    this.tax,
    this.discount,
  });
  final String id, name;
  final String? serviceId, packageId;
  final int quantity;
  final MoneyValue? price, total, tax, discount;
}

class RecordHistory {
  const RecordHistory({
    required this.status,
    this.id = '',
    this.previous = '',
    this.note = '',
    this.role = '',
    this.date,
  });
  final String id, status, previous, note, role;
  final String? date;
}

class BookingChange {
  const BookingChange({
    required this.id,
    required this.kind,
    required this.status,
    required this.reason,
    this.date,
    this.start,
    this.end,
    this.decisionReason,
  });
  final String id, kind, status, reason;
  final String? date, start, end, decisionReason;
}

class BookingPolicy {
  const BookingPolicy({
    this.service = '',
    this.cancellation = '',
    this.refund = '',
    this.terms = '',
  });
  final String service, cancellation, refund, terms;
}

class BookingDetails {
  const BookingDetails({
    required this.summary,
    required this.lines,
    required this.history,
    required this.changes,
    required this.policies,
    required this.canCancel,
    required this.canReschedule,
    required this.actionReason,
    this.start,
    this.end,
    this.notes = '',
    this.subtotal,
    this.discount,
    this.tax,
    this.platformFee,
    this.advance,
    this.refundEstimate,
    this.refundNote = '',
    this.address,
  });
  final BookingSummary summary;
  final List<BookingLine> lines;
  final List<RecordHistory> history;
  final List<BookingChange> changes;
  final List<BookingPolicy> policies;
  final bool canCancel, canReschedule;
  final String actionReason, notes, refundNote;
  final String? start, end;
  final MoneyValue? subtotal,
      discount,
      tax,
      platformFee,
      advance,
      refundEstimate;
  final CustomerAddress? address;
}

class BookingPreview {
  const BookingPreview({
    required this.token,
    required this.service,
    required this.vendor,
    required this.lines,
    required this.policy,
    this.eventName = '',
    this.date,
    this.start,
    this.endsAt,
    this.remainingCapacity,
    this.subtotal,
    this.discount,
    this.tax,
    this.platformFee,
    this.total,
    this.advance,
    this.address,
  });
  final String token, service, vendor, eventName;
  final String? date, start, endsAt;
  final List<BookingLine> lines;
  final BookingPolicy policy;
  final int? remainingCapacity;
  final MoneyValue? subtotal, discount, tax, platformFee, total, advance;
  final CustomerAddress? address;
}

class BookingDraft {
  const BookingDraft({
    required this.serviceId,
    required this.key,
    this.commerce = false,
    this.packageId = '',
    this.eventId = '',
    this.date = '',
    this.start = '',
    this.quantity = 1,
    this.requirements = '',
    this.coupon = '',
    this.addressId = '',
    this.locationMode = '',
    this.vendorLocationId = '',
    this.optionalItems = const {},
  });
  final String serviceId,
      key,
      packageId,
      eventId,
      date,
      start,
      requirements,
      coupon,
      addressId,
      locationMode,
      vendorLocationId;
  final int quantity;
  final bool commerce;
  final Map<int, int> optionalItems;
  Map<String, Object?> toJson({String? reviewToken, bool accepted = false}) =>
      commerce
      ? {
          'serviceId': serviceId,
          if (packageId.isNotEmpty) 'packageId': packageId,
          'quantity': quantity,
          if (date.isNotEmpty) 'date': date,
          if (start.isNotEmpty) 'start': start,
          if (addressId.isNotEmpty) 'addressId': addressId,
          'instructions': requirements,
          'idempotencyKey': key,
          'reviewToken': ?reviewToken,
          'termsAccepted': accepted,
        }
      : {
          'serviceId': serviceId,
          'eventId': eventId,
          if (packageId.isNotEmpty) 'packageId': packageId,
          'quantity': quantity,
          'requirements': requirements,
          'coupon': coupon,
          if (addressId.isNotEmpty) 'billingAddressId': addressId,
          if (locationMode.isNotEmpty) 'locationMode': locationMode,
          if (vendorLocationId.isNotEmpty) 'vendorLocationId': vendorLocationId,
          'items': [
            for (final item in optionalItems.entries)
              {'id': item.key, 'quantity': item.value},
          ],
          'reviewToken': ?reviewToken,
        };
  BookingDraft copyWith({
    String? key,
    bool? commerce,
    String? packageId,
    String? eventId,
    String? date,
    String? start,
    int? quantity,
    String? requirements,
    String? coupon,
    String? addressId,
    String? locationMode,
    String? vendorLocationId,
    Map<int, int>? optionalItems,
  }) => BookingDraft(
    serviceId: serviceId,
    key: key ?? this.key,
    commerce: commerce ?? this.commerce,
    packageId: packageId ?? this.packageId,
    eventId: eventId ?? this.eventId,
    date: date ?? this.date,
    start: start ?? this.start,
    quantity: quantity ?? this.quantity,
    requirements: requirements ?? this.requirements,
    coupon: coupon ?? this.coupon,
    addressId: addressId ?? this.addressId,
    locationMode: locationMode ?? this.locationMode,
    vendorLocationId: vendorLocationId ?? this.vendorLocationId,
    optionalItems: Map.unmodifiable(optionalItems ?? this.optionalItems),
  );
}

class ReservationAvailability {
  const ReservationAvailability({
    required this.available,
    this.remaining,
    this.startsAt,
    this.endsAt,
  });
  final bool available;
  final int? remaining;
  final String? startsAt, endsAt;
}

class BookingChangeInput {
  const BookingChangeInput({
    required this.kind,
    required this.reason,
    this.date,
    this.start,
    this.end,
    this.location,
  });
  final String kind, reason;
  final String? date, start, end;
  final EventLocation? location;
  Map<String, Object?> toJson() => {
    'kind': kind,
    'reason': reason.trim(),
    if (kind == 'Reschedule') ...{
      'date': date,
      'start': start?.isEmpty == true ? null : start,
      'end': end?.isEmpty == true ? null : end,
      if (location != null) 'location': location!.toJson(),
    },
  };
}

const bookingFilters = [
  '',
  'Pending',
  'Confirmed',
  'Upcoming',
  'Completed',
  'Cancelled',
];
