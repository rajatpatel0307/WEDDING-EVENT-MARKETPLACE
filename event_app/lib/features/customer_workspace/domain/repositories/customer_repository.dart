import '../../../../core/utils/request_cancellation.dart';
import '../entities/workspace_entities.dart';
import '../../../events/events.dart';
import '../../../bookings/bookings.dart';
import '../../../addresses/addresses.dart';
import '../../../cart/cart.dart';
import '../../../orders/orders.dart';
import '../../../marketplace/marketplace.dart';

abstract interface class CustomerRepository {
  Future<CustomerDashboard> dashboard(RequestCancellation cancel);
  Future<RecordPage<CustomerEvent>> events({
    int page = 1,
    String status = '',
    RequestCancellation? cancel,
  });
  Future<EventDetails> event(
    String id, {
    int guestPage = 1,
    RequestCancellation? cancel,
  });
  Future<MutationResult> saveEvent(EventInput input, {String? id});
  Future<MutationResult> archiveEvent(String id);
  Future<EventLocation?> eventLocation(String id, RequestCancellation cancel);
  Future<MutationResult> saveEventLocation(
    String id, {
    EventLocation? location,
    String? addressId,
    bool remove = false,
  });
  Future<MutationResult> saveGuest(
    String eventId,
    EventGuest guest, {
    bool create = false,
    bool remove = false,
  });
  Future<RecordPage<BookingSummary>> bookings({
    int page = 1,
    String status = '',
    RequestCancellation? cancel,
  });
  Future<BookingDetails> booking(String id, RequestCancellation cancel);
  Future<BookingPreview> previewBooking(BookingDraft draft);
  Future<MutationResult> submitBooking(
    BookingDraft draft,
    BookingPreview preview,
  );
  Future<ReservationAvailability> availability(
    String serviceId, {
    int quantity = 1,
    String date = '',
    String start = '',
    RequestCancellation? cancel,
  });
  Future<MutationResult> changeBooking(String id, BookingChangeInput input);
  Future<RecordPage<CustomerAddress>> addresses({
    int page = 1,
    RequestCancellation? cancel,
  });
  Future<CustomerAddress> address(String id, RequestCancellation cancel);
  Future<MutationResult> saveAddress(
    CustomerAddress address, {
    bool create = false,
    bool remove = false,
    bool makeDefault = false,
  });
  Future<ShoppingCart> cart(RequestCancellation cancel);
  Future<MutationResult> setCart(String serviceId, int quantity);
  Future<MutationResult> removeCart(String serviceId);
  Future<PurchasePreview> purchasePreview(String addressId, String key);
  Future<MutationResult> placeOrder(
    String addressId,
    String key,
    PurchasePreview preview,
  );
  Future<RecordPage<OrderSummary>> orders({
    int page = 1,
    String status = '',
    String query = '',
    RequestCancellation? cancel,
  });
  Future<MutationResult?> checkoutOutcome(String kind, String key);
  Future<OrderDetails> order(String id, RequestCancellation cancel);
  Future<List<MarketplaceListing>> wishlist(RequestCancellation cancel);
  Future<MutationResult> saveWishlist(
    String id,
    String type, {
    bool remove = false,
  });
}
