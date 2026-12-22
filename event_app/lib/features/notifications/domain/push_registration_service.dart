abstract class PushRegistrationService {
  Future<bool> start(String owner, {bool requestPermission = false});
  Future<void> disable();
  void dispose();
}
