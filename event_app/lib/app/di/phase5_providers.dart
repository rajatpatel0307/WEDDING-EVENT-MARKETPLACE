import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import '../routing/app_router.dart';
import '../../core/network/customer_api_client.dart';
import '../../features/auth/auth_ui.dart';
import '../../features/customer_workspace/customer_workspace_ui.dart';
import '../../features/payments/payments.dart';
import '../../features/payments/data/payment_repository.dart';
import '../../features/payments/data/payment_attempt_store.dart';
import '../../features/payments/data/native_checkout.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/chat/chat_ui.dart';
import '../../features/notifications/notifications.dart';
import '../../features/notifications/notifications_ui.dart';
import '../../features/notifications/data/notification_repository.dart';
import '../../features/notifications/data/push_service.dart';

final authenticatedRestProvider = Provider(
  (ref) => CustomerApiClient(
    ref.watch(apiClientProvider),
    webOrigin: ref.watch(appConfigProvider).webOrigin,
    refresh: () => ref.read(authSessionProvider.notifier).refreshSession(),
    communicationRole: () =>
        ref.read(authSessionProvider).asData?.value?.role ?? 'Customer',
  ),
);
final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => ApiPaymentRepository(ref.watch(authenticatedRestProvider)),
);
final paymentAttemptStoreProvider = Provider<PaymentAttemptStore>(
  (ref) => SecurePaymentAttemptStore(),
);
final nativeCheckoutProvider = Provider<NativeCheckout>((ref) {
  ref.watch(customerIdentityProvider);
  final c = RazorpayCheckout();
  ref.onDispose(c.dispose);
  return c;
});
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ApiChatRepository(ref.watch(authenticatedRestProvider)),
);
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => ApiNotificationRepository(ref.watch(authenticatedRestProvider)),
);
final pushServiceProvider = Provider<PushRegistrationService>((ref) {
  final service = PushService(
    ref.watch(notificationRepositoryProvider),
    (id) async {
      final owner = ref.read(communicationIdentityProvider);
      if (owner == null) return;
      final destination = await ref
          .read(notificationRepositoryProvider)
          .destination(recordId(id));
      if (!ref.mounted || ref.read(communicationIdentityProvider) != owner) {
        return;
      }
      try {
        await ref.read(notificationRepositoryProvider).markRead(id);
      } catch (_) {}
      if (!ref.mounted || ref.read(communicationIdentityProvider) != owner) {
        return;
      }
      refreshNotifications(ref);
      ref
          .read(appRouterProvider)
          .push(
            destination ??
                communicationPath(
                  '/notifications',
                  ref.read(authSessionProvider).asData?.value?.role ??
                      'Customer',
                ),
          );
    },
    () {
      if (ref.mounted) refreshNotifications(ref);
    },
    suppressForeground: (id) async {
      final owner = ref.read(communicationIdentityProvider),
          visible = ref.read(visibleConversationProvider);
      if (owner == null || visible == null) return false;
      final route = await ref
          .read(notificationRepositoryProvider)
          .destination(id);
      return ref.mounted &&
          owner == ref.read(communicationIdentityProvider) &&
          visible == ref.read(visibleConversationProvider) &&
          route ==
              communicationPath(
                '/chat/$visible',
                ref.read(authSessionProvider).asData?.value?.role ?? 'Customer',
              );
    },
    onOpenInbox: () async {
      if (ref.read(communicationIdentityProvider) == null) return;
      ref
          .read(appRouterProvider)
          .push(
            communicationPath(
              '/notifications',
              ref.read(authSessionProvider).asData?.value?.role ?? 'Customer',
            ),
          );
    },
  );
  ref.onDispose(service.dispose);
  return service;
});
