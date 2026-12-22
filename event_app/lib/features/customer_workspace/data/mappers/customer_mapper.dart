import '../../customer_workspace.dart';

abstract final class CustomerMapper {
  static Map<String, dynamic> object(Object? value) =>
      value as Map<String, dynamic>;
  static String text(Object? value) => value?.toString() ?? '';
  static String id(Object? value) {
    final result = text(value);
    if (result.isEmpty) throw const FormatException('Missing record ID.');
    return result;
  }

  static int count(Object? value) {
    if (value == null) return 0;
    final raw = value.toString();
    if (!RegExp(r'^-?\d+(?:\.0+)?$').hasMatch(raw)) {
      throw const FormatException('Invalid record quantity.');
    }
    return int.parse(raw.split('.').first);
  }

  static bool flag(Object? value) => value == true || value == 1;
  static List<T> list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) => List.unmodifiable(
    ((value ?? []) as List).map((row) => parse(object(row))),
  );
  static String? day(Object? value) =>
      value == null ? null : text(value).split('T').first;
  static RecordPage<T> page<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    final j = object(value);
    return RecordPage(
      rows: list(j['rows'], parse),
      total: count(j['total']),
      page: count(j['page']),
      pageSize: count(j['pageSize']),
    );
  }

  static MutationResult result(Object? value) {
    final j = object(value);
    return MutationResult(
      id: j['id'] == null ? null : id(j['id'] as String),
      number: j['number'] as String?,
      message: text(j['message']).isEmpty ? 'Saved.' : text(j['message']),
    );
  }

  static CustomerEvent event(Map<String, dynamic> j) => CustomerEvent(
    id: id(j['id']),
    name: text(j['name']),
    type: text(j['type']),
    date: day(j['eventDate']) ?? '',
    endDate: day(j['endDate']),
    city: text(j['city']),
    state: text(j['state']),
    guests: count(j['guests']),
    status: text(j['status']),
    startTime: j['startTime'] as String?,
    endTime: j['endTime'] as String?,
    brideName: text(j['brideName']),
    groomName: text(j['groomName']),
    description: text(j['description']),
    updatedAt: j['updatedAt'] as String?,
    budget: MoneyValue.parse(j['budget']),
    committed: MoneyValue.parse(j['committed']),
    bookedServices: count(j['bookedServices']),
  );
  static BookingSummary bookingSummary(Map<String, dynamic> j) =>
      BookingSummary(
        id: id(j['id']),
        number: text(j['number']),
        status: text(j['status']),
        paymentStatus: text(j['paymentStatus']),
        vendor: text(j['vendor']),
        services: text(j['services']),
        event: text(j['event']),
        eventId: j['eventId'] as String?,
        date: day(j['bookingDate']),
        createdAt: j['createdAt'] as String?,
        amount: MoneyValue.parse(j['amount']),
        paid: MoneyValue.parse(j['paid']),
        remaining: MoneyValue.parse(j['remaining']),
      );
  static CustomerDashboard dashboard(Object? value) {
    final j = object(value), s = object(j['stats']);
    return CustomerDashboard(
      activeEvents: count(s['events']),
      upcomingBookings: count(s['bookings']),
      wishlist: count(s['wishlist']),
      spent: MoneyValue.parse(s['spent']),
      event: j['event'] == null ? null : event(object(j['event'])),
      bookings: list(j['bookings'], bookingSummary),
      unread: count(s['unread']),
      notifications: list(
        j['notifications'],
        (row) => CustomerActivity(
          id: id(row['id']),
          title: text(row['title']),
          message: text(row['message']),
          date: row['createdAt'] as String?,
          isRead: flag(row['isRead']),
        ),
      ),
    );
  }

  static EventGuest guest(Map<String, dynamic> j) => EventGuest(
    id: id(j['id']),
    name: text(j['name']),
    status: text(j['status']),
    email: text(j['email']),
    phone: text(j['phone']),
    group: text(j['group']),
    invitation: text(j['invitation']),
    attendees: count(j['attendees']),
    dietary: text(j['dietary']),
    notes: text(j['notes']),
  );
  static EventDetails eventDetails(Object? value) {
    final j = object(value),
        financial = object(j['financial'] ?? {}),
        stats = object(j['guestStats'] ?? {});
    return EventDetails(
      event: event(object(j['event'])),
      bookings: list(j['bookings'], bookingSummary),
      guests: list(j['guests'], guest),
      guestTotal: count(j['guestTotal']),
      confirmedGuests: count(stats['confirmed']),
      committed: MoneyValue.parse(financial['committed']),
      captured: MoneyValue.parse(financial['captured']),
    );
  }

  static CustomerAddress address(Map<String, dynamic> j) => CustomerAddress(
    id: text(j['id'] ?? j['AddressId']),
    type: text(j['type'] ?? j['AddressType']).isEmpty
        ? 'Home'
        : text(j['type'] ?? j['AddressType']),
    fullName: text(j['fullName'] ?? j['FullName']),
    phone: text(j['phone'] ?? j['Phone']),
    line1: text(j['line1'] ?? j['AddressLine1']),
    line2: text(j['line2'] ?? j['AddressLine2']),
    landmark: text(j['landmark'] ?? j['Landmark']),
    city: text(j['city'] ?? j['City']),
    state: text(j['state'] ?? j['State']),
    district: text(j['district'] ?? j['District']),
    country: text(j['country'] ?? j['Country']),
    postalCode: text(j['postalCode'] ?? j['PostalCode']),
    latitude: double.tryParse(text(j['latitude'] ?? j['Latitude'])),
    longitude: double.tryParse(text(j['longitude'] ?? j['Longitude'])),
    isDefault: flag(j['isDefault'] ?? j['IsDefault']),
  );
  static EventLocation? eventLocation(Object? value) {
    if (value == null) return null;
    final j = object(value);
    return EventLocation(
      address: address(j),
      type: text(j['type']),
      name: text(j['name']),
      venue: text(j['venue']),
      contactName: text(j['contactName']),
      contactPhone: text(j['contactPhone']),
      instructions: text(j['instructions']),
    );
  }

  static BookingPolicy policy(Map<String, dynamic> j) => BookingPolicy(
    service: text(j['service']),
    cancellation: text(j['cancellation']),
    refund: text(j['refund']),
    terms: text(j['terms']),
  );
  static BookingLine bookingLine(Map<String, dynamic> j) => BookingLine(
    id: text(j['id']),
    name: text(j['name']),
    quantity: count(j['quantity']),
    serviceId: j['serviceId'] as String?,
    packageId: j['packageId'] as String?,
    price: MoneyValue.parse(j['price']),
    total: MoneyValue.parse(j['total']),
    tax: MoneyValue.parse(j['tax']),
    discount: MoneyValue.parse(j['discount']),
  );
  static RecordHistory history(Map<String, dynamic> j) => RecordHistory(
    id: text(j['id']),
    status: text(j['status']),
    previous: text(j['previous'] ?? j['previousStatus']),
    note: text(j['note']),
    role: text(j['role']),
    date: j['createdAt'] as String?,
  );
  static BookingDetails booking(Object? value) {
    final j = object(value),
        b = object(j['booking']),
        checkout = object(j['checkout'] ?? {}),
        e = object(checkout['event'] ?? {}),
        a = object(j['actions'] ?? {});
    return BookingDetails(
      summary: bookingSummary({
        'id': b['BookingId'],
        'number': b['BookingNumber'],
        'status': b['BookingStatus'],
        'paymentStatus': b['PaymentStatus'],
        'eventId': b['EventId'],
        'event': e['name'],
        'vendor': checkout['vendor'],
        'bookingDate': b['BookingDate'],
        'amount': b['TotalAmount'],
        'paid': b['PaidAmount'],
        'remaining': b['RemainingAmount'],
        'createdAt': b['CreatedAt'],
      }),
      lines: list(j['items'], bookingLine),
      history: list(j['history'], history),
      changes: list(
        j['requests'],
        (r) => BookingChange(
          id: id(r['id']),
          kind: text(r['kind']),
          status: text(r['status']),
          reason: text(r['reason']),
          date: day(r['date']),
          start: r['start'] as String?,
          end: r['end'] as String?,
          decisionReason: r['decisionReason'] as String?,
        ),
      ),
      policies: list(j['policy'], policy),
      canCancel: a['cancel'] == true,
      canReschedule: a['reschedule'] == true,
      actionReason: text(a['reason']),
      start: b['StartTime'] == null ? null : clock(b['StartTime']),
      end: b['EndTime'] == null ? null : clock(b['EndTime']),
      notes: text(b['CustomerNotes']),
      subtotal: MoneyValue.parse(b['SubTotal']),
      discount: MoneyValue.parse(b['DiscountAmount']),
      tax: MoneyValue.parse(b['TaxAmount']),
      platformFee: MoneyValue.parse(b['PlatformFee']),
      advance: MoneyValue.parse(b['AdvanceAmount']),
      refundEstimate: MoneyValue.parse(j['refundEstimate']),
      refundNote: text(j['refundNote']),
      address: e['location'] == null ? null : address(object(e['location'])),
    );
  }

  static String clock(Object? v) {
    final s = text(v);
    return s.contains('T')
        ? s.split('T')[1].substring(0, 5)
        : s.length >= 5
        ? s.substring(0, 5)
        : s;
  }

  static BookingPreview bookingPreview(Object? value) {
    final j = object(value), e = object(j['event'] ?? {});
    return BookingPreview(
      token: id(j['reviewToken']),
      service: text(j['service']),
      vendor: text(j['vendor']),
      eventName: text(e['name']),
      date: day(e['date'] ?? j['date']),
      start: j['startsAt'] as String?,
      endsAt: j['endsAt'] as String?,
      remainingCapacity: j['remaining'] == null ? null : count(j['remaining']),
      lines: list(j['items'], bookingLine),
      policy: policy(object(j['terms'] ?? {})),
      subtotal: MoneyValue.parse(j['subtotal']),
      discount: MoneyValue.parse(j['discount']),
      tax: MoneyValue.parse(j['tax']),
      platformFee: MoneyValue.parse(j['platformFee']),
      total: MoneyValue.parse(j['total']),
      advance: MoneyValue.parse(j['advance']),
      address: (j['address'] ?? e['location']) == null
          ? null
          : address(object(j['address'] ?? e['location'])),
    );
  }

  static CartLine cartLine(Map<String, dynamic> j) => CartLine(
    id: id(j['id']),
    productId: text(j['productId']),
    name: text(j['name']),
    quantity: count(j['quantity']),
    vendor: text(j['vendor']),
    image: j['image'] as String?,
    price: MoneyValue.parse(j['price']),
    total: MoneyValue.parse(j['total']),
    tax: MoneyValue.parse(j['tax']),
    shipping: MoneyValue.parse(j['shipping']),
    stock: j['stock'] == null ? null : count(j['stock']),
    minimum: j['minimum'] == null ? null : count(j['minimum']),
    maximum: j['maximum'] == null ? null : count(j['maximum']),
    unavailable: j['unavailable'] as String?,
  );
  static ShoppingCart cart(Object? value) {
    final j = object(value);
    return ShoppingCart(
      lines: list(j['lines'], cartLine),
      subtotal: MoneyValue.parse(j['subtotal']),
      tax: MoneyValue.parse(j['tax']),
      shipping: MoneyValue.parse(j['shipping']),
      total: MoneyValue.parse(j['total']),
      checkoutError: j['checkoutError'] as String?,
    );
  }

  static PurchasePreview purchasePreview(Object? value) {
    final j = object(value);
    return PurchasePreview(
      token: id(j['reviewToken']),
      lines: list(j['lines'], cartLine),
      address: address(object(j['address'])),
      subtotal: MoneyValue.parse(j['subtotal']),
      tax: MoneyValue.parse(j['tax']),
      shipping: MoneyValue.parse(j['shipping']),
      discount: MoneyValue.parse(j['discount']),
      total: MoneyValue.parse(j['total']),
    );
  }

  static OrderSummary orderSummary(Map<String, dynamic> j) => OrderSummary(
    id: id(j['id']),
    number: text(j['number']),
    status: text(j['status']),
    paymentStatus: text(j['paymentStatus']),
    createdAt: j['createdAt'] as String?,
    total: MoneyValue.parse(j['total']),
    name: text(j['name']),
    items: text(j['items']),
    vendor: text(j['itemVendor'] ?? j['vendor']),
    image: j['image'] as String?,
    quantity: j['quantity'] == null ? null : count(j['quantity']),
    lineCount: j['lineCount'] == null ? null : count(j['lineCount']),
    statusUpdatedAt: j['statusUpdatedAt'] as String?,
  );
  static OrderDetails order(Object? value) {
    final j = object(value);
    return OrderDetails(
      summary: orderSummary(j),
      address: address(object(j['address'])),
      lines: list(
        j['lines'],
        (r) => OrderLine(
          id: id(r['id']),
          name: text(r['name']),
          quantity: count(r['quantity']),
          status: text(r['status']),
          vendor: text(r['vendor']),
          image: r['image'] as String?,
          serviceId: r['serviceId'] as String?,
          price: MoneyValue.parse(r['price']),
          total: MoneyValue.parse(r['total']),
          tax: MoneyValue.parse(r['tax']),
          shipping: MoneyValue.parse(r['shipping']),
        ),
      ),
      history: list(j['history'], history),
      subtotal: MoneyValue.parse(j['subtotal']),
      tax: MoneyValue.parse(j['tax']),
      shipping: MoneyValue.parse(j['shipping']),
      discount: MoneyValue.parse(j['discount']),
      invoiceAvailable: j['invoiceAvailable'] == true,
      invoiceNumber: j['invoiceNumber'] as String?,
    );
  }
}
