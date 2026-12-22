import '../../../../core/utils/money_value.dart';
import '../../../events/events.dart';
import '../../../bookings/bookings.dart';
export '../../../../core/utils/money_value.dart';

class RecordPage<T> {
  const RecordPage({
    required this.rows,
    required this.total,
    this.page = 1,
    this.pageSize = 20,
  });
  final List<T> rows;
  final int total, page, pageSize;
  bool get hasMore => page * pageSize < total;
}

class CustomerDashboard {
  const CustomerDashboard({
    required this.activeEvents,
    required this.upcomingBookings,
    required this.wishlist,
    required this.spent,
    required this.event,
    required this.bookings,
    this.notifications = const [],
    this.unread = 0,
  });
  final int activeEvents, upcomingBookings, wishlist;
  final MoneyValue? spent;
  final CustomerEvent? event;
  final List<BookingSummary> bookings;
  final List<CustomerActivity> notifications;
  final int unread;
}

class CustomerActivity {
  const CustomerActivity({
    required this.id,
    required this.title,
    required this.message,
    this.date,
    this.isRead = false,
  });
  final String id, title, message;
  final String? date;
  final bool isRead;
}

class MutationResult {
  const MutationResult({this.id, this.number, required this.message});
  final String? id, number;
  final String message;
}
