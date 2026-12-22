import 'notification_models.dart';

abstract class NotificationRepository {
  Future<NotificationPage> inbox(int page, String category, bool unread);
  Future<int> unread();
  Future<void> markRead(String? id);
  Future<String?> destination(String id);
  Future<void> register(String registration, String token, String platform);
  Future<void> unregister(String registration);
  Future<NotificationPreferences> preferences();
  Future<void> savePreferences(NotificationPreferences preferences);
}
