import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/presentation/app_feedback.dart';
import '../../../core/theme/app_icons.dart';
import '../../../shared/widgets/workspace_widgets.dart';
import '../../auth/auth_ui.dart';
import 'notification_providers.dart';

class DeviceNotificationCard extends ConsumerStatefulWidget {
  const DeviceNotificationCard({super.key});
  @override
  ConsumerState<DeviceNotificationCard> createState() =>
      _DeviceNotificationCardState();
}

class _DeviceNotificationCardState
    extends ConsumerState<DeviceNotificationCard> {
  bool _busy = false;

  Future<void> _action(Future<String?> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final message = await work();
      if (mounted) {
        ref.invalidate(phoneNotificationStatusProvider);
        if (message != null) {
          final messenger = ScaffoldMessenger.of(context);
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(AppSnackBar(content: Text(message)));
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(AppSnackBar(content: Text(workspaceError(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(phoneNotificationStatusProvider).asData?.value;
    final enabled = status?.enabled == true;
    return WorkspacePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.notification,
                color: Theme.of(context).colorScheme.primary,
                size: 22,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Phone notifications',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                enabled ? 'Allowed' : 'Off',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            enabled
                ? status!.backgroundReady
                      ? 'Get booking updates and message alerts, even when MarryNest isn’t open.'
                      : 'Live updates can appear on your phone while MarryNest is open. Closed-app alerts aren’t available in this build.'
                : 'Allow notifications to receive booking updates and message alerts on this phone.',
            style: const TextStyle(fontSize: 12, height: 1.7),
          ),
          const SizedBox(height: 7),
          const Text(
            'Sound and banners follow your phone settings.',
            style: TextStyle(fontSize: 11, height: 1.6),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (!enabled)
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _action(() async {
                          final owner = ref.read(communicationIdentityProvider);
                          if (owner == null) return null;
                          final allowed = await ref
                              .read(pushServiceProvider)
                              .start(owner, requestPermission: true);
                          return allowed
                              ? 'Phone notifications enabled.'
                              : 'Device notifications are unavailable or not permitted. Your in-app inbox is still available.';
                        }),
                  child: Text(
                    _busy ? 'Please wait…' : 'Enable device notifications',
                  ),
                ),
              if (enabled)
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _action(() async {
                          final shown = await ref
                              .read(pushServiceProvider)
                              .testNotification();
                          return shown
                              ? 'Test notification sent. Check your notification tray.'
                              : 'Allow notifications in your phone settings, then try again.';
                        }),
                  icon: const Icon(AppIcons.send, size: 16),
                  label: const Text('Send test notification'),
                ),
              if (defaultTargetPlatform == TargetPlatform.android)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _action(() async {
                          await ref.read(pushServiceProvider).openSettings();
                          return null;
                        }),
                  child: const Text('Phone settings'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
