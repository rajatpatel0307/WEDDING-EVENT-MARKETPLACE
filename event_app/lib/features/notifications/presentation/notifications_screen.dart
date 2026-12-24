import '../../vendor_workspace/presentation/vendor_components.dart';
import '../../auth/auth_ui.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/presentation/app_feedback.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/workspace_widgets.dart';
import '../domain/notification_models.dart';
import 'notification_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int page = 1;
  String category = 'all';
  bool unread = false, busy = false;
  Future<void> action(Future<void> Function() work) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await work();
      if (mounted) {
        ref.invalidate(notificationsProvider);
        ref.invalidate(notificationUnreadProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(AppSnackBar(content: Text(workspaceError(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = notificationsProvider((
      page: page,
      category: category,
      unread: unread,
    ));
    return WorkspaceScaffold(
      allowVendor: true,
      title: 'Notifications',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding:
              ref.watch(authSessionProvider).asData?.value?.role == 'Vendor'
              ? vendorPagePadding(context)
              : const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const WorkspaceHeading(
              'Notifications',
              description: 'Stay close to every update.',
            ),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => action(
                          () => ref
                              .read(notificationRepositoryProvider)
                              .markRead(null),
                        ),
                  child: const Text('Mark all as read'),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => action(() async {
                          final owner = ref.read(communicationIdentityProvider);
                          if (owner != null) {
                            final enabled = await ref
                                .read(pushServiceProvider)
                                .start(owner, requestPermission: true);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                AppSnackBar(
                                  content: Text(
                                    enabled
                                        ? 'Notification permissions saved.'
                                        : 'Device notifications are unavailable or not permitted. Your in-app inbox is still available.',
                                  ),
                                ),
                              );
                            }
                          }
                        }),
                  child: const Text('Enable device notifications'),
                ),
                TextButton(
                  onPressed: () => context.push(
                    communicationPath(
                      '/notifications/settings',
                      ref.read(authSessionProvider).asData?.value?.role ??
                          'Customer',
                    ),
                  ),
                  child: const Text('Notification preferences'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: category,
              isExpanded: true,
              items: [
                for (final c in ['all', 'chat', 'booking', 'general'])
                  DropdownMenuItem(
                    value: c,
                    child: Text(c == 'all' ? 'All categories' : c),
                  ),
              ],
              onChanged: (v) => setState(() {
                category = v!;
                page = 1;
              }),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Unread only'),
              value: unread,
              onChanged: (v) => setState(() {
                unread = v;
                page = 1;
              }),
            ),
            WorkspaceAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('${data.unread} unread notifications'),
                  const SizedBox(height: 14),
                  if (data.rows.isEmpty)
                    const WorkspacePanel(
                      child: Text(
                        'You’re all caught up. No notifications to show.',
                      ),
                    ),
                  for (final n in data.rows)
                    WorkspacePanel(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          n.category == 'chat'
                              ? AppIcons.chat
                              : AppIcons.notification,
                          color: n.read
                              ? const Color(0xffa19681)
                              : const Color(0xff315642),
                        ),
                        title: Text(
                          n.title,
                          style: TextStyle(
                            fontWeight: n.read
                                ? FontWeight.normal
                                : FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.message),
                            Text(workspaceDate(n.createdAt)),
                            if (!n.read) const Text('Unread'),
                          ],
                        ),
                        onTap: busy
                            ? null
                            : () => action(() async {
                                final owner = ref.read(
                                  communicationIdentityProvider,
                                );
                                final repo = ref.read(
                                  notificationRepositoryProvider,
                                );
                                final route = await repo.destination(n.id);
                                await repo.markRead(n.id);
                                if (context.mounted &&
                                    owner ==
                                        ref.read(
                                          communicationIdentityProvider,
                                        ) &&
                                    route != null) {
                                  context.push(route);
                                }
                              }),
                        trailing: !n.read
                            ? IconButton(
                                tooltip: 'Mark as read',
                                icon: const Icon(AppIcons.check),
                                onPressed: busy
                                    ? null
                                    : () => action(
                                        () => ref
                                            .read(
                                              notificationRepositoryProvider,
                                            )
                                            .markRead(n.id),
                                      ),
                              )
                            : null,
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: page > 1
                            ? () => setState(() => page--)
                            : null,
                        child: const Text('Previous'),
                      ),
                      Text('Page $page'),
                      TextButton(
                        onPressed: data.hasMore
                            ? () => setState(() => page++)
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationPreferencesScreen extends ConsumerStatefulWidget {
  const NotificationPreferencesScreen({super.key});
  @override
  ConsumerState<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends ConsumerState<NotificationPreferencesScreen> {
  bool? chat, booking;
  bool busy = false;
  Object? error;
  @override
  Widget build(BuildContext context) {
    ref.listen(communicationIdentityProvider, (_, _) {
      if (mounted) {
        setState(() {
          chat = null;
          booking = null;
          error = null;
        });
      }
    });
    return WorkspaceScaffold(
      allowVendor: true,
      title: 'Notification Preferences',
      child: ListView(
        padding: ref.watch(authSessionProvider).asData?.value?.role == 'Vendor'
            ? vendorPagePadding(context)
            : const EdgeInsets.all(21),
        children: [
          const WorkspaceHeading(
            'Your notification preferences',
            description: 'Choose optional alerts for your account. Essential booking and payment updates remain available.',
          ),
          if (error != null) WorkspaceProblem(error: error),
          WorkspaceAsync(
            value: ref.watch(notificationPreferencesProvider),
            retry: () => ref.invalidate(notificationPreferencesProvider),
            builder: (value) => WorkspacePanel(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Chat alerts'),
                    value: chat ?? value.chatEnabled,
                    onChanged: busy ? null : (v) => setState(() => chat = v),
                  ),
                  SwitchListTile(
                    title: const Text('Optional booking reminders'),
                    value: booking ?? value.bookingEnabled,
                    onChanged: busy ? null : (v) => setState(() => booking = v),
                  ),
                  const Text(
                    'Device permissions are managed separately. Your inbox is available even when push notifications are disabled.',
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final owner = ref.read(
                              communicationIdentityProvider,
                            );
                            setState(() {
                              busy = true;
                              error = null;
                            });
                            try {
                              await ref
                                  .read(notificationRepositoryProvider)
                                  .savePreferences(
                                    NotificationPreferences(
                                      chatEnabled: chat ?? value.chatEnabled,
                                      bookingEnabled:
                                          booking ?? value.bookingEnabled,
                                    ),
                                  );
                              if (mounted &&
                                  owner ==
                                      ref.read(communicationIdentityProvider)) {
                                ref.invalidate(notificationPreferencesProvider);
                                setState(() {
                                  chat = null;
                                  booking = null;
                                });
                              }
                            } catch (e) {
                              if (mounted &&
                                  owner ==
                                      ref.read(communicationIdentityProvider)) {
                                setState(() => error = e);
                              }
                            } finally {
                              if (mounted) setState(() => busy = false);
                            }
                          },
                    child: Text(busy ? 'Saving…' : 'Save preferences'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
