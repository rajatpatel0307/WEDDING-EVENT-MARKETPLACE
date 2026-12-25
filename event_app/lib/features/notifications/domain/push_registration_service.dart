abstract class PushRegistrationService {
  Future<bool> start(String owner, {bool requestPermission = false});
  Future<void> disable();
  void dispose();
  Future<void> receive(String? notificationId) async {}
  Future<PhoneNotificationStatus> status() async =>
      const PhoneNotificationStatus();
  Future<bool> testNotification() async => false;
  Future<void> openSettings() async {}
}

class PhoneNotificationStatus {
  const PhoneNotificationStatus({
    this.enabled = false,
    this.backgroundReady = false,
  });
  final bool enabled, backgroundReady;
}
