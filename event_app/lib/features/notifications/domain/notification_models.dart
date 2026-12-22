import '../../payments/payments.dart';

String? notificationDestination(
  Map<String, dynamic> record, {
  String role = 'Customer',
}) {
  final type = jsonText(record['ReferenceType']), raw = record['ReferenceId'];
  if (!['Booking', 'Order', 'Conversation'].contains(type)) return null;
  String id;
  try {
    id = recordId(raw);
  } catch (_) {
    return null;
  }
  return switch (type) {
    'Booking' => '${role == 'Vendor' ? '/vendor' : ''}/bookings/$id',
    'Order' => '${role == 'Vendor' ? '/vendor' : ''}/orders/$id',
    'Conversation' => '${role == 'Vendor' ? '/vendor' : ''}/chat/$id',
    _ => null,
  };
}

class AppNotification {
  AppNotification.fromJson(Map<String, dynamic> j)
    : id = recordId(j['id']),
      title = jsonText(j['title']),
      message = jsonText(j['message']),
      category = jsonText(j['category']),
      createdAt = jsonText(j['createdAt']),
      read = jsonFlag(j['isRead']),
      destination = notificationDestination(j);
  final String id, title, message, category, createdAt;
  final bool read;
  final String? destination;
}

class NotificationPage {
  NotificationPage.fromJson(Map<String, dynamic> j)
    : rows = jsonRows(j['rows']).map(AppNotification.fromJson).toList(),
      unread = int.parse('${jsonObject(j['summary'])['unread']}'),
      hasMore = j['hasMore'] == true;
  final List<AppNotification> rows;
  final int unread;
  final bool hasMore;
}

class PushHint {
  const PushHint(this.notificationId, this.registrationId);
  final String notificationId, registrationId;
  static PushHint? parse(Map<String, dynamic> j) {
    try {
      return PushHint(
        recordId(j['notificationId']),
        recordId(j['registrationId']),
      );
    } catch (_) {
      return null;
    }
  }
}

class NotificationPreferences {
  const NotificationPreferences({
    required this.chatEnabled,
    required this.bookingEnabled,
  });
  factory NotificationPreferences.fromJson(Map<String, dynamic> j) =>
      NotificationPreferences(
        chatEnabled: jsonFlag(j['chatEnabled']),
        bookingEnabled: jsonFlag(j['bookingEnabled']),
      );
  final bool chatEnabled, bookingEnabled;
  Map<String, Object?> toJson() => {
    'chatEnabled': chatEnabled,
    'bookingEnabled': bookingEnabled,
  };
}
