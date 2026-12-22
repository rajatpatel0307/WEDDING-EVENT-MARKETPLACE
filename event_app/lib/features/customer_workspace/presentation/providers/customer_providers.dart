import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../../auth/auth_ui.dart';
import '../../customer_workspace.dart';
export '../../../../app/di/providers.dart' show customerRepositoryProvider;

/// Watching only identity/role keeps refresh from discarding drafts; logout or
/// an account switch disposes every account-specific request and state.
final customerIdentityProvider = Provider<String?>(
  (ref) => ref.watch(
    authSessionProvider.select((s) {
      final user = s.asData?.value;
      return user?.role == 'Customer' ? user!.id : null;
    }),
  ),
);
CustomerRepository requireCustomer(Ref ref) {
  if (ref.watch(customerIdentityProvider) == null) {
    throw const CustomerAccessRequired();
  }
  return ref.watch(customerRepositoryProvider);
}

class CustomerAccessRequired implements Exception {
  const CustomerAccessRequired();
}

RequestCancellation customerCancellation(Ref ref) {
  final c = RequestCancellation();
  ref.onDispose(c.cancel);
  return c;
}

final customerDashboardProvider = FutureProvider.autoDispose(
  (ref) => requireCustomer(ref).dashboard(customerCancellation(ref)),
);
typedef PageQuery = ({int page, String status});
final customerEventsProvider = FutureProvider.autoDispose
    .family<RecordPage<CustomerEvent>, PageQuery>(
      (ref, q) => requireCustomer(ref).events(
        page: q.page,
        status: q.status,
        cancel: customerCancellation(ref),
      ),
    );
final customerEventProvider = FutureProvider.autoDispose
    .family<EventDetails, ({String id, int guestPage})>(
      (ref, q) => requireCustomer(
        ref,
      ).event(q.id, guestPage: q.guestPage, cancel: customerCancellation(ref)),
    );
final eventLocationProvider = FutureProvider.autoDispose
    .family<EventLocation?, String>(
      (ref, id) =>
          requireCustomer(ref).eventLocation(id, customerCancellation(ref)),
    );
final customerBookingsProvider = FutureProvider.autoDispose
    .family<RecordPage<BookingSummary>, PageQuery>(
      (ref, q) => requireCustomer(ref).bookings(
        page: q.page,
        status: q.status,
        cancel: customerCancellation(ref),
      ),
    );
final customerBookingProvider = FutureProvider.autoDispose
    .family<BookingDetails, String>(
      (ref, id) => requireCustomer(ref).booking(id, customerCancellation(ref)),
    );
final customerAddressesProvider = FutureProvider.autoDispose
    .family<RecordPage<CustomerAddress>, int>(
      (ref, page) =>
          requireCustomer(ref)
              .addresses(page: page, cancel: customerCancellation(ref)),
    );
final customerAddressProvider = FutureProvider.autoDispose
    .family<CustomerAddress, String>(
      (ref, id) => requireCustomer(ref).address(id, customerCancellation(ref)),
    );
final customerCartProvider = FutureProvider.autoDispose(
  (ref) => requireCustomer(ref).cart(customerCancellation(ref)),
);
typedef OrderPageQuery = ({int page, String status, String query});
final customerOrdersProvider = FutureProvider.autoDispose
    .family<RecordPage<OrderSummary>, PageQuery>(
      (ref, q) => requireCustomer(ref).orders(
        page: q.page,
        status: q.status,
        cancel: customerCancellation(ref),
      ),
    );
final searchedCustomerOrdersProvider = FutureProvider.autoDispose
    .family<RecordPage<OrderSummary>, OrderPageQuery>(
      (ref, q) => requireCustomer(ref).orders(
        page: q.page,
        status: q.status,
        query: q.query,
        cancel: customerCancellation(ref),
      ),
    );
final customerOrderProvider = FutureProvider.autoDispose
    .family<OrderDetails, String>(
      (ref, id) => requireCustomer(ref).order(id, customerCancellation(ref)),
    );
final customerWishlistProvider = FutureProvider.autoDispose(
  (ref) => requireCustomer(ref).wishlist(customerCancellation(ref)),
);

class SelectedCustomerEvent extends Notifier<String> {
  @override
  String build() {
    ref.watch(customerIdentityProvider);
    return '';
  }

  void select(String id) => state = id;
}

final selectedCustomerEventProvider =
    NotifierProvider<SelectedCustomerEvent, String>(SelectedCustomerEvent.new);

void invalidateCustomerRecords(Ref ref) {
  ref.invalidate(customerDashboardProvider);
  ref.invalidate(customerEventsProvider);
  ref.invalidate(customerEventProvider);
  ref.invalidate(eventLocationProvider);
  ref.invalidate(customerBookingsProvider);
  ref.invalidate(customerBookingProvider);
  ref.invalidate(customerAddressesProvider);
  ref.invalidate(customerAddressProvider);
  ref.invalidate(customerCartProvider);
  ref.invalidate(customerOrdersProvider);
  ref.invalidate(searchedCustomerOrdersProvider);
  ref.invalidate(customerOrderProvider);
}
