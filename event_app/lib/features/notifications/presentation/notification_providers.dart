import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../customer_workspace/customer_workspace_ui.dart';
import '../../payments/payments_ui.dart';
import '../../chat/chat_ui.dart';
import '../../auth/auth_ui.dart';
import '../../../app/di/phase5_providers.dart';
export '../../../app/di/phase5_providers.dart'
    show notificationRepositoryProvider, pushServiceProvider;
import '../domain/notification_models.dart';
import '../domain/push_registration_service.dart';

final phoneNotificationStatusProvider =
    FutureProvider.autoDispose<PhoneNotificationStatus>((ref) {
      if (ref.watch(communicationIdentityProvider) == null) {
        return const PhoneNotificationStatus();
      }
      return ref.watch(pushServiceProvider).status();
    });

typedef NotificationQuery = ({int page, String category, bool unread});
final notificationPreferencesProvider =
    FutureProvider.autoDispose<NotificationPreferences>((ref) {
      if (ref.watch(communicationIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      return ref.watch(notificationRepositoryProvider).preferences();
    });
final notificationsProvider = FutureProvider.autoDispose
    .family<NotificationPage, NotificationQuery>((ref, q) {
      if (ref.watch(communicationIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      ref.listen(socketSignalsProvider, (_, next) {
        if ([
          'connected',
          'new_notification',
          'notification_read',
          'notification_count_updated',
        ].contains(next.asData?.value.event)) {
          ref.invalidateSelf();
        }
      });
      return ref
          .watch(notificationRepositoryProvider)
          .inbox(q.page, q.category, q.unread);
    });
final notificationUnreadProvider = FutureProvider.autoDispose<int>((ref) {
  if (ref.watch(communicationIdentityProvider) == null) return 0;
  ref.listen(socketSignalsProvider, (_, next) {
    if ([
      'connected',
      'new_notification',
      'notification_read',
      'notification_count_updated',
    ].contains(next.asData?.value.event)) {
      ref.invalidateSelf();
    }
  });
  return ref.watch(notificationRepositoryProvider).unread();
});
void refreshNotifications(Ref ref) {
  ref.invalidate(notificationsProvider);
  ref.invalidate(notificationUnreadProvider);
  ref.invalidate(conversationsProvider);
  invalidateCustomerRecords(ref);
  ref.invalidate(paymentSummaryProvider);
  ref.invalidate(paymentHistoryProvider);
}

final communicationLifecycleProvider = Provider<void>((ref) {
  final owner = ref.watch(communicationIdentityProvider);
  final push = ref.watch(pushServiceProvider);
  ref.listen(authSessionProvider, (_, next) {
    if (!next.isLoading && next.asData?.value == null) {
      push.disable().catchError((_) {});
    }
  });
  if (owner != null) {
    scheduleMicrotask(() {
      push.start(owner).catchError((_) => false);
    });
  }
  ref.listen(socketSignalsProvider, (_, next) {
    final signal = next.asData?.value;
    if (signal?.event == 'new_notification') {
      unawaited(push.receive(signal!.payload['id'] as String?));
    }
    if ([
      'connected',
      'new_notification',
      'order_updated',
    ].contains(next.asData?.value.event)) {
      refreshNotifications(ref);
    }
  });
});
