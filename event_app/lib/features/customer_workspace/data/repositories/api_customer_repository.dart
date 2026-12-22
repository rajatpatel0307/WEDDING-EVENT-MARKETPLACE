import '../../../../core/network/customer_api_client.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../customer_workspace.dart';
import '../../../marketplace/marketplace.dart';
import '../../../marketplace/marketplace_data.dart';
import '../mappers/customer_mapper.dart';

class ApiCustomerRepository implements CustomerRepository {
  ApiCustomerRepository(this.client);
  final CustomerApiClient client;
  Future<Object?> read(
    String path, {
    Map<String, Object?>? query,
    RequestCancellation? cancel,
  }) => client.request(path, query: query, cancellation: cancel);
  Future<MutationResult> mutate(
    String path,
    String method, [
    Map<String, Object?> body = const {},
  ]) async {
    final response = await client.request(path, method: method, body: body);
    try {
      final result = CustomerMapper.result(response);
      if (method == 'POST' &&
          const [
            '/events',
            '/addresses',
            '/bookings',
            '/booking-checkout',
            '/orders',
          ].contains(path) &&
          result.id == null) {
        throw const FormatException('Missing created record.');
      }
      return result;
    } catch (_) {
      // A committed write can have an unreadable response. Never invite a new
      // submission until its outcome has been checked against server records.
      throw const CustomerFailure(
        'The response could not be verified. Check your records before trying again.',
        unknown: true,
      );
    }
  }

  @override
  Future<CustomerDashboard> dashboard(RequestCancellation cancel) async =>
      CustomerMapper.dashboard(await read('/dashboard', cancel: cancel));
  @override
  Future<RecordPage<CustomerEvent>> events({
    int page = 1,
    String status = '',
    RequestCancellation? cancel,
  }) async => CustomerMapper.page(
    await read(
      '/records/events',
      query: {'page': page, 'pageSize': 20, 'status': status},
      cancel: cancel,
    ),
    CustomerMapper.event,
  );
  @override
  Future<EventDetails> event(
    String id, {
    int guestPage = 1,
    RequestCancellation? cancel,
  }) async => CustomerMapper.eventDetails(
    await read(
      '/events/${Uri.encodeComponent(id)}',
      query: {'guestPage': guestPage},
      cancel: cancel,
    ),
  );
  @override
  Future<MutationResult> saveEvent(EventInput input, {String? id}) => mutate(
    id == null ? '/events' : '/events/${Uri.encodeComponent(id)}',
    id == null ? 'POST' : 'PUT',
    input.toJson(),
  );
  @override
  Future<MutationResult> archiveEvent(String id) =>
      mutate('/events/${Uri.encodeComponent(id)}/archive', 'POST');
  @override
  Future<EventLocation?> eventLocation(
    String id,
    RequestCancellation cancel,
  ) async => CustomerMapper.eventLocation(
    await read('/events/${Uri.encodeComponent(id)}/location', cancel: cancel),
  );
  @override
  Future<MutationResult> saveEventLocation(
    String id, {
    EventLocation? location,
    String? addressId,
    bool remove = false,
  }) => mutate(
    '/events/${Uri.encodeComponent(id)}/location',
    remove ? 'DELETE' : 'PUT',
    remove
        ? {}
        : addressId != null
        ? {'addressId': addressId}
        : location!.toJson(),
  );
  @override
  Future<MutationResult> saveGuest(
    String eventId,
    EventGuest guest, {
    bool create = false,
    bool remove = false,
  }) => mutate(
    '/events/${Uri.encodeComponent(eventId)}/guests${create ? '' : '/${Uri.encodeComponent(guest.id)}'}',
    remove
        ? 'DELETE'
        : create
        ? 'POST'
        : 'PUT',
    remove
        ? {}
        : {
            'name': guest.name,
            'email': guest.email,
            'phone': guest.phone,
            'group': guest.group,
            'status': guest.status,
            'invitation': guest.invitation,
            'attendees': guest.attendees,
            'dietary': guest.dietary,
            'notes': guest.notes,
          },
  );
  @override
  Future<RecordPage<BookingSummary>> bookings({
    int page = 1,
    String status = '',
    RequestCancellation? cancel,
  }) async => CustomerMapper.page(
    await read(
      '/records/bookings',
      query: {'page': page, 'pageSize': 20, 'status': status},
      cancel: cancel,
    ),
    CustomerMapper.bookingSummary,
  );
  @override
  Future<BookingDetails> booking(String id, RequestCancellation cancel) async =>
      CustomerMapper.booking(
        await read('/bookings/${Uri.encodeComponent(id)}', cancel: cancel),
      );
  @override
  Future<BookingPreview> previewBooking(BookingDraft draft) async =>
      CustomerMapper.bookingPreview(
        await client.request(
          draft.commerce ? '/booking-checkout/preview' : '/bookings/preview',
          method: 'POST',
          body: draft.toJson(),
        ),
      );
  @override
  Future<MutationResult> submitBooking(
    BookingDraft draft,
    BookingPreview preview,
  ) => mutate(
    draft.commerce ? '/booking-checkout' : '/bookings',
    'POST',
    draft.toJson(reviewToken: preview.token, accepted: true),
  );
  @override
  Future<ReservationAvailability> availability(
    String serviceId, {
    int quantity = 1,
    String date = '',
    String start = '',
    RequestCancellation? cancel,
  }) async {
    final j = CustomerMapper.object(
      await client.request(
        '/services/${Uri.encodeComponent(serviceId)}/booking-availability',
        public: true,
        query: {
          'quantity': quantity,
          if (date.isNotEmpty) 'date': date,
          if (start.isNotEmpty) 'start': start,
        },
        cancellation: cancel,
      ),
    );
    return ReservationAvailability(
      available: j['available'] == true,
      remaining: j['remaining'] == null
          ? null
          : CustomerMapper.count(j['remaining']),
      startsAt: j['startsAt'] as String?,
      endsAt: j['endsAt'] as String?,
    );
  }

  @override
  Future<MutationResult> changeBooking(String id, BookingChangeInput input) =>
      mutate(
        '/bookings/${Uri.encodeComponent(id)}/change-requests',
        'POST',
        input.toJson(),
      );
  @override
  Future<RecordPage<CustomerAddress>> addresses({
    int page = 1,
    RequestCancellation? cancel,
  }) async => CustomerMapper.page(
    await read(
      '/addresses',
      query: {'page': page, 'pageSize': 50},
      cancel: cancel,
    ),
    CustomerMapper.address,
  );
  @override
  Future<CustomerAddress> address(
    String id,
    RequestCancellation cancel,
  ) async => CustomerMapper.address(
    CustomerMapper.object(
      await read('/addresses/${Uri.encodeComponent(id)}', cancel: cancel),
    ),
  );
  @override
  Future<MutationResult> saveAddress(
    CustomerAddress address, {
    bool create = false,
    bool remove = false,
    bool makeDefault = false,
  }) => mutate(
    '/addresses${create ? '' : '/${Uri.encodeComponent(address.id)}'}${makeDefault ? '/default' : ''}',
    makeDefault
        ? 'PATCH'
        : remove
        ? 'DELETE'
        : create
        ? 'POST'
        : 'PUT',
    remove || makeDefault ? {} : address.toJson(),
  );
  @override
  Future<ShoppingCart> cart(RequestCancellation cancel) async =>
      CustomerMapper.cart(await read('/cart', cancel: cancel));
  @override
  Future<MutationResult> setCart(String serviceId, int quantity) => mutate(
    '/cart/items',
    'PUT',
    {'serviceId': serviceId, 'quantity': quantity},
  );
  @override
  Future<MutationResult> removeCart(String serviceId) =>
      mutate('/cart/items/${Uri.encodeComponent(serviceId)}', 'DELETE');
  @override
  Future<PurchasePreview> purchasePreview(String addressId, String key) async =>
      CustomerMapper.purchasePreview(
        await client.request(
          '/cart/preview',
          method: 'POST',
          body: {'addressId': addressId, 'idempotencyKey': key},
        ),
      );
  @override
  Future<MutationResult> placeOrder(
    String addressId,
    String key,
    PurchasePreview preview,
  ) => mutate('/orders', 'POST', {
    'addressId': addressId,
    'idempotencyKey': key,
    'reviewToken': preview.token,
    'termsAccepted': true,
  });
  @override
  Future<RecordPage<OrderSummary>> orders({
    int page = 1,
    String status = '',
    String query = '',
    RequestCancellation? cancel,
  }) async => CustomerMapper.page(
    await read(
      '/orders',
      query: {'page': page, 'pageSize': 20, 'status': status, 'q': query},
      cancel: cancel,
    ),
    CustomerMapper.orderSummary,
  );
  @override
  Future<OrderDetails> order(String id, RequestCancellation cancel) async =>
      CustomerMapper.order(
        await read('/orders/${Uri.encodeComponent(id)}', cancel: cancel),
      );
  @override
  Future<MutationResult?> checkoutOutcome(String kind, String key) async {
    final j = CustomerMapper.object(
      await read(
        '/checkout-outcomes/${Uri.encodeComponent(kind)}/${Uri.encodeComponent(key)}',
      ),
    );
    return j['found'] == true
        ? MutationResult(
            id: CustomerMapper.id(j['id']),
            number: CustomerMapper.text(j['number']),
            message: 'Existing checkout found. Review its current status.',
          )
        : null;
  }

  @override
  Future<List<MarketplaceListing>> wishlist(RequestCancellation cancel) async =>
      MarketplaceMapper.list(
        await read('/wishlist', cancel: cancel),
        MarketplaceMapper.listing,
      );
  @override
  Future<MutationResult> saveWishlist(
    String id,
    String type, {
    bool remove = false,
  }) => remove
      ? mutate('/wishlist/${Uri.encodeComponent(id)}', 'DELETE')
      : mutate('/wishlist', 'POST', {'id': id, 'type': type});
}
