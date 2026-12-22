import '../domain/notification_repository.dart';
export '../domain/notification_repository.dart';
import '../../../core/network/customer_api_client.dart';
import '../../payments/payments.dart';
import '../domain/notification_models.dart';

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this.client);
  final CustomerApiClient client;
  @override
  Future<NotificationPreferences> preferences() async =>
      NotificationPreferences.fromJson(
        jsonObject(await request('/notification-preferences')),
      );
  @override
  Future<void> savePreferences(NotificationPreferences preferences) async {
    await request(
      '/notification-preferences',
      method: 'PUT',
      body: preferences.toJson(),
    );
  }

  Future<Object?> request(
    String path, {
    String method = 'GET',
    Map<String, Object?>? body,
    Map<String, Object?>? query,
  }) => client.request(
    path,
    method: method,
    body: body,
    query: query,
    communication: true,
  );
  @override
  Future<NotificationPage> inbox(
    int page,
    String category,
    bool unread,
  ) async => NotificationPage.fromJson(
    jsonObject(
      await request(
        '/notifications',
        query: {
          'page': page,
          'category': category,
          'unread': unread ? '1' : '0',
        },
      ),
    ),
  );
  @override
  Future<int> unread() async => int.parse(
    '${jsonObject(await request('/notifications/unread-count'))['count']}',
  );
  @override
  Future<void> markRead(String? id) async {
    await request(
      id == null
          ? '/notifications/read-all'
          : '/notifications/${recordId(id)}/read',
      method: 'PATCH',
      body: {},
    );
  }

  @override
  Future<String?> destination(String id) async {
    final role = client.communicationRole?.call() ?? 'Customer';
    final record = jsonObject(
      await request('/notification-details/${recordId(id)}'),
    );
    final route = notificationDestination(record, role: role);
    if (role == 'Vendor' && route != null) {
      final target = recordId(record['ReferenceId']);
      final type = record['ReferenceType'];
      if (type == 'Booking' || type == 'Order') {
        await client.request(
          '/${type == 'Booking' ? 'bookings' : 'orders'}/$target',
          area: RestArea.vendor,
        );
      } else if (type == 'Conversation') {
        await request('/conversations/$target');
      }
    }
    return route;
  }

  @override
  Future<void> register(
    String registration,
    String token,
    String platform,
  ) async {
    await request(
      '/devices',
      method: 'POST',
      body: {
        'registrationId': registration,
        'token': token,
        'platform': platform,
      },
    );
  }

  @override
  Future<void> unregister(String registration) async {
    await request('/devices/${recordId(registration)}', method: 'DELETE');
  }
}
