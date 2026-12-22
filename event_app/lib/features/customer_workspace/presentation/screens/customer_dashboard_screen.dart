import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/workspace_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../auth/auth_ui.dart';
import '../../../marketplace/marketplace_ui.dart';
import '../../customer_workspace.dart';
import '../providers/customer_providers.dart';

class CustomerDashboardScreen extends ConsumerWidget {
  const CustomerDashboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(customerDashboardProvider),
        user = ref.watch(authSessionProvider).asData?.value;
    return WorkspaceScaffold(
      title: 'Dashboard',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(customerDashboardProvider);
          ref.invalidate(customerOrdersProvider);
          await settleWorkspaceRefresh(
            ref.read(customerDashboardProvider.future),
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            WorkspaceHeading(
              'Your celebration starts here.',
              eyebrow: 'A BEAUTIFUL BEGINNING',
              description:
                  'Welcome back, ${user?.firstName ?? 'there'}. Let’s bring your vision to life.',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: () => context.push('/events/create'),
                icon: const Icon(AppIcons.calendar, size: 16),
                label: const Text('Create an event'),
              ),
            ),
            const SizedBox(height: 21),
            ClipRRect(
              borderRadius: AppRadius.photo,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 330),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        AppAssets.weddingGarden,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xF2202C1E),
                              Color(0xBF303B25),
                              Color(0x592D3523),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(21),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'EVERY LITTLE DETAIL, BEAUTIFULLY YOURS',
                            style: TextStyle(
                              fontSize: 8,
                              letterSpacing: 1.4,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Plan your\nperfect wedding.',
                            style: AppTypography.display.copyWith(
                              fontSize: 34,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Your people. Your vision. One unforgettable celebration. Bring it all together, one beautiful detail at a time.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              height: 1.8,
                            ),
                          ),
                          const SizedBox(height: 21),
                          OutlinedButton(
                            onPressed: () => context.go('/explore'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white),
                            ),
                            child: const Text('Find your dream team'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 21),
            WorkspaceAsync(
              value: value,
              retry: () => ref.invalidate(customerDashboardProvider),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final columns =
                          MediaQuery.textScalerOf(context).scale(12) > 19
                          ? 1
                          : 2;
                      return Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: [
                          for (final stat in [
                            (
                              'Active events',
                              '${data.activeEvents}',
                              'Your celebrations',
                              '/events',
                            ),
                            (
                              'Upcoming bookings',
                              '${data.upcomingBookings}',
                              'Getting closer to the day',
                              '/bookings',
                            ),
                            (
                              'Wishlist items',
                              '${data.wishlist}',
                              'Saved with love',
                              '/wishlist',
                            ),
                            (
                              'Total spent',
                              workspaceMoney(data.spent),
                              'Successful INR payments',
                              '/bookings',
                            ),
                          ])
                            SizedBox(
                              width:
                                  (bounds.maxWidth - 14 * (columns - 1)) /
                                  columns,
                              child: Card(
                                child: InkWell(
                                  onTap: () => context.push(stat.$4),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stat.$1,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: WorkspaceColors.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          stat.$2,
                                          style: const TextStyle(
                                            fontSize: 26,
                                            color: WorkspaceColors.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          stat.$3,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: WorkspaceColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 21),
                  WorkspacePanel(
                    title: 'Your upcoming event',
                    child: data.event == null
                        ? Column(
                            children: [
                              const Text('Your story starts with a date'),
                              const SizedBox(height: 7),
                              const Text(
                                'Create your first event to keep your budget, guests and vendors together.',
                              ),
                              TextButton(
                                onPressed: () => context.push('/events/create'),
                                child: const Text('Plan my event'),
                              ),
                            ],
                          )
                        : _UpcomingEvent(event: data.event!),
                  ),
                  WorkspacePanel(
                    title: 'Your planning journey',
                    child: _PlanningJourney(data: data),
                  ),
                  WorkspacePanel(
                    title: 'Your latest bookings',
                    child: data.bookings.isEmpty
                        ? Column(
                            children: [
                              const Text('Your dream team is waiting'),
                              const Text(
                                'Your booking requests and confirmations will appear here.',
                              ),
                              TextButton(
                                onPressed: () => context.go('/explore'),
                                child: const Text('Discover services'),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              for (final b in data.bookings)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    b.vendor.isEmpty ? b.number : b.vendor,
                                  ),
                                  subtitle: Text(
                                    '${b.services}\n${workspaceDate(b.date)} · ${workspaceMoney(b.amount)}',
                                  ),
                                  trailing: const Icon(
                                    AppIcons.arrow,
                                    size: 16,
                                  ),
                                  onTap: () =>
                                      context.push('/bookings/${b.id}'),
                                ),
                              TextButton(
                                onPressed: () => context.go('/bookings'),
                                child: const Text('View all bookings'),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            WorkspaceAsync(
              value: value,
              retry: () => ref.invalidate(customerDashboardProvider),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WorkspacePanel(
                    title: 'Payment status · recent bookings',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!data.bookings.any(
                          (b) => (b.remaining?.minor ?? 0) > 0,
                        ))
                          const Text(
                            'No outstanding balance reported in your recent bookings.',
                          ),
                        for (final b in data.bookings.where(
                          (b) => (b.remaining?.minor ?? 0) > 0,
                        ))
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(b.number),
                            subtitle: Text(
                              '${b.paymentStatus} · ${workspaceMoney(b.remaining)} remaining',
                            ),
                            onTap: () => context.push('/bookings/${b.id}'),
                          ),
                      ],
                    ),
                  ),
                  WorkspacePanel(
                    title: 'Recent account activity',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('${data.unread} unread updates'),
                        if (data.notifications.isEmpty)
                          const Text('No recent account updates.'),
                        for (final activity in data.notifications)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(activity.title),
                            subtitle: Text(
                              '${activity.message}\n${workspaceDate(activity.date)}',
                            ),
                            isThreeLine: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            WorkspacePanel(
              title: 'Recent orders',
              child: WorkspaceAsync(
                value: ref.watch(customerOrdersProvider((page: 1, status: ''))),
                retry: () => ref.invalidate(customerOrdersProvider),
                builder: (orders) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (orders.rows.isEmpty)
                      const Text('Your orders will appear here.'),
                    for (final order in orders.rows.take(3))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(order.number),
                        subtitle: Text(
                          '${order.status} · Payment ${order.paymentStatus}\n${workspaceMoney(order.total)}',
                        ),
                        onTap: () => context.push('/orders/${order.id}'),
                      ),
                    TextButton(
                      onPressed: () => context.push('/orders'),
                      child: const Text('View all orders'),
                    ),
                  ],
                ),
              ),
            ),
            WorkspacePanel(
              title: 'Find your kind of extraordinary',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('The people behind your perfect day'),
                  const SizedBox(height: 14),
                  WorkspaceAsync(
                    value: ref.watch(catalogProvider),
                    retry: () => ref.invalidate(catalogProvider),
                    builder: (catalog) => Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final c in catalog.categories)
                          OutlinedButton(
                            onPressed: () {
                              ref
                                  .read(exploreFiltersProvider.notifier)
                                  .openCategory(c.id);
                              context.go('/explore');
                            },
                            child: Text(c.name),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final link in const [
                  ('My Events', '/events'),
                  ('My Orders', '/orders'),
                  ('My Cart', '/cart'),
                  ('Addresses', '/addresses'),
                  ('Saved items', '/wishlist'),
                ])
                  TextButton(
                    onPressed: () => context.push(link.$2),
                    child: Text(link.$1),
                  ),
              ],
            ),
            const Center(
              child: Text(
                'MarryNest · Thoughtfully planned. Wholeheartedly celebrated.',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingEvent extends StatelessWidget {
  const _UpcomingEvent({required this.event});
  final CustomerEvent event;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      WorkspaceStatus(event.type),
      const SizedBox(height: 10),
      Text(event.name, style: AppTypography.display.copyWith(fontSize: 24)),
      const SizedBox(height: 7),
      Text('${event.city}, ${event.state}'),
      const SizedBox(height: 14),
      Text('Event date: ${workspaceDate(event.date)}'),
      Text('Guest count: ${event.guests} guests'),
      MoneyRow('Your budget', event.budget),
      Text('${event.bookedServices} booked services'),
      MoneyRow('Committed', event.committed),
      FilledButton(
        onPressed: () => context.push('/events/${event.id}'),
        child: const Text('Manage event'),
      ),
    ],
  );
}

class _PlanningJourney extends StatelessWidget {
  const _PlanningJourney({required this.data});
  final CustomerDashboard data;
  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        'Create your event',
        data.event != null,
        data.event == null ? '/events/create' : '/events/${data.event!.id}',
      ),
      (
        'Find your dream team',
        (data.event?.bookedServices ?? 0) > 0,
        '/explore',
      ),
      (
        'Confirm your bookings',
        data.bookings.any(
          (b) => ['Confirmed', 'Completed', 'InProgress'].contains(b.status),
        ),
        '/bookings',
      ),
      ('Make it official', (data.spent?.minor ?? 0) > 0, '/bookings'),
    ];
    final done = steps.where((s) => s.$2).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${done * 25}%',
          style: AppTypography.display.copyWith(
            fontSize: 38,
            color: WorkspaceColors.primary,
          ),
        ),
        Text('$done of 4 milestones complete'),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: done / 4),
        for (final step in steps)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              step.$2 ? AppIcons.check : AppIcons.calendar,
              size: 18,
            ),
            title: Text(step.$1),
            trailing: const Icon(AppIcons.arrow, size: 16),
            onTap: () => context.push(step.$3),
          ),
      ],
    );
  }
}
