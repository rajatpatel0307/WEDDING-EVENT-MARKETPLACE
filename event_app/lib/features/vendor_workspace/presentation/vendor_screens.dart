import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../vendor_workspace.dart';
import '../../../core/theme/vendor_theme.dart';
import 'vendor_providers.dart';
import 'vendor_widgets.dart';

class VendorDashboardScreen extends ConsumerStatefulWidget {
  const VendorDashboardScreen({super.key, this.analytics = false});
  final bool analytics;
  @override
  ConsumerState<VendorDashboardScreen> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<VendorDashboardScreen> {
  String period = 'monthly', from = '', to = '';
  final filterForm = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) {
    final q = (period: period, from: from, to: to),
        provider = vendorDashboardProvider(q);
    return VendorScaffold(
      title: widget.analytics ? 'Analytics' : 'Dashboard',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          ref.invalidate(vendorAccessProvider);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            VendorHeading(
              widget.analytics ? 'Analytics' : 'Your business at a glance',
              description:
                  'Stay connected to your services, bookings and earnings.',
            ),
            Form(
              key: filterForm,
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: period,
                    decoration: const InputDecoration(
                      labelText: 'Reporting period',
                    ),
                    items: [
                      for (final p in ['daily', 'weekly', 'monthly'])
                        DropdownMenuItem(value: p, child: Text(p)),
                    ],
                    onChanged: (v) => setState(() => period = v!),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: 145,
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'From (YYYY-MM-DD)',
                          ),
                          onChanged: (v) => from = v.trim(),
                        ),
                      ),
                      SizedBox(
                        width: 145,
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'To (YYYY-MM-DD)',
                          ),
                          onChanged: (v) => to = v.trim(),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => setState(() {}),
                        child: const Text('Apply dates'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 21),
            ref
                .watch(provider)
                .when(
                  skipLoadingOnRefresh: false,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => VendorPanel(
                    title: 'Unable to load analytics',
                    children: [
                      Text('$e'),
                      TextButton(
                        onPressed: () => ref.invalidate(provider),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                  data: (d) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final m in const [
                            ('totalServices', 'Total services'),
                            ('activeServices', 'Active services'),
                            ('pendingApproval', 'Pending approval'),
                            ('totalBookings', 'Total bookings'),
                            ('bookingRequests', 'Booking requests'),
                            ('upcomingBookings', 'Upcoming bookings'),
                            ('completedBookings', 'Completed bookings'),
                            ('totalRevenue', 'Total revenue'),
                            ('pendingPayout', 'Pending payout'),
                            ('averageRating', 'Average rating'),
                            ('unreadMessages', 'Unread messages'),
                            ('unreadNotifications', 'Unread notifications'),
                          ])
                            SizedBox(
                              width: 150,
                              child: VendorPanel(
                                title: m.$2,
                                children: [
                                  Text(
                                    [
                                          'totalRevenue',
                                          'pendingPayout',
                                        ].contains(m.$1)
                                        ? vendorMoney(d.stats[m.$1])
                                        : vendorText(d.stats[m.$1]).isEmpty
                                        ? 'Unavailable'
                                        : vendorText(d.stats[m.$1]),
                                    style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final link in const [
                            ('Add Service', '/vendor/services/new'),
                            ('Manage Bookings', '/vendor/bookings'),
                            ('Manage Orders', '/vendor/orders'),
                            ('Update Availability', '/vendor/calendar'),
                            ('View Earnings', '/vendor/earnings'),
                          ])
                            OutlinedButton(
                              onPressed: () => context.push(link.$2),
                              child: Text(link.$1),
                            ),
                        ],
                      ),
                      const SizedBox(height: 21),
                      VendorPanel(
                        title: 'Revenue overview',
                        children: [
                          Text('${vendorDate(d.from)} – ${vendorDate(d.to)}'),
                          const SizedBox(height: 14),
                          VendorChart(
                            series: d.series,
                            keyName: 'revenue',
                            money: true,
                          ),
                        ],
                      ),
                      VendorPanel(
                        title: 'Booking analytics',
                        children: [
                          VendorChart(series: d.series, keyName: 'bookings'),
                        ],
                      ),
                      if (widget.analytics) ...[
                        VendorPanel(
                          title: 'Revenue by service',
                          children: [
                            if (d.byService.isEmpty) vendorEmpty(),
                            for (final r in d.byService)
                              vendorPair(
                                vendorText(r['name']),
                                vendorMoney(r['amount']),
                              ),
                          ],
                        ),
                        VendorPanel(
                          title: 'Revenue by category',
                          children: [
                            if (d.byCategory.isEmpty) vendorEmpty(),
                            for (final r in d.byCategory)
                              vendorPair(
                                vendorText(r['name']),
                                vendorMoney(r['amount']),
                              ),
                          ],
                        ),
                      ],
                      for (final section in [
                        ('Recent booking requests', d.requests),
                        ('Upcoming bookings', d.upcoming),
                      ])
                        VendorPanel(
                          title: section.$1,
                          children: [
                            if (section.$2.isEmpty) vendorEmpty(),
                            for (final r in section.$2)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(vendorText(r['number'])),
                                subtitle: Text(
                                  '${vendorText(r['customer'])}\n${vendorDate(vendorText(r['eventDate']))} · ${vendorText(r['status'])}',
                                ),
                                trailing: const Icon(AppIcons.arrow),
                                onTap: () =>
                                    context.push('/vendor/bookings/${r['id']}'),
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

class VendorChart extends StatelessWidget {
  const VendorChart({
    super.key,
    required this.series,
    required this.keyName,
    this.money = false,
  });
  final List<Map<String, dynamic>> series;
  final String keyName;
  final bool money;
  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) {
      return vendorEmpty('No activity in this reporting period.');
    }
    final maximum = series.fold<double>(
      0,
      (m, r) => math.max(m, num.tryParse('${r[keyName]}')?.toDouble() ?? 0),
    );
    return SizedBox(
      height: 180 + 60 * MediaQuery.textScalerOf(context).scale(1),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: series.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final r = series[i],
              value = num.tryParse('${r[keyName]}')?.toDouble(),
              label = vendorText(r['key']);
          return Semantics(
            label: '$label: ${money ? vendorMoney(r[keyName]) : r[keyName]}',
            child: SizedBox(
              width: 80,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    money ? vendorMoney(r[keyName]) : vendorText(r[keyName]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 30,
                    height: maximum > 0 && value != null
                        ? 120 * value / maximum
                        : 1,
                    decoration: BoxDecoration(
                      color: money
                          ? VendorColors.chart
                          : VendorColors.chartSecondary,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    label,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class VendorEarningsScreen extends ConsumerWidget {
  const VendorEarningsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => VendorScaffold(
    title: 'Earnings',
    child: RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(vendorEarningsProvider);
        await settleWorkspaceRefresh(ref.read(vendorEarningsProvider.future));
      },
      child: ListView(
        padding: const EdgeInsets.all(21),
        children: [
          const VendorHeading(
            'Earnings',
            description: 'Your recorded booking payments, commissions and vendor payables.',
          ),
          ref
              .watch(vendorEarningsProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('$e'),
                data: (d) => Column(
                  children: [
                    for (final m in [
                      ('Captured payments', d.captured),
                      ('Completed refunds', d.refunded),
                      ('Platform commission', d.commission),
                      ('Approved available payables', d.available),
                      ('On hold', d.held),
                      ('Processing payouts', d.processing),
                      ('Paid payouts', d.paid),
                    ])
                      VendorPanel(
                        title: m.$1,
                        children: [
                          Text(
                            workspaceMoney(m.$2),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    vendorPair('Failed payouts', d.failed),
                  ],
                ),
              ),
          const VendorPanel(
            title: 'Settlement policy',
            children: [
              Text(
                'Payouts are managed by the platform. Available payables are approved pending settlement records, not a withdrawable wallet balance. Product-order revenue is not included in this booking earnings report.',
              ),
            ],
          ),
          for (final link in const [
            ('Transactions', 'transactions'),
            ('Commission & settlements', 'settlements'),
            ('Payout history', 'payouts'),
          ])
            OutlinedButton(
              onPressed: () => context.push('/vendor/${link.$2}'),
              child: Text(link.$1),
            ),
        ],
      ),
    ),
  );
}

/// Shared read-only record lists use explicit field labels, never a JSON viewer.
class VendorRecordsScreen extends ConsumerStatefulWidget {
  const VendorRecordsScreen({super.key, required this.section});
  final String section;
  @override
  ConsumerState<VendorRecordsScreen> createState() => _RecordsState();
}

class _RecordsState extends ConsumerState<VendorRecordsScreen> {
  int page = 1;
  String search = '';
  String get section =>
      widget.section == 'settlements' ? 'revenue' : widget.section;
  @override
  Widget build(BuildContext context) {
    final provider = vendorDataProvider(
      vendorRead('/records/$section', query: {'page': page, 'q': search}),
    );
    final title =
        {
          'packages': 'Service Packages',
          'items': 'Service Items',
          'revenue': 'Commission & settlements',
          'payouts': 'Payouts',
          'transactions': 'Transactions',
          'offers': 'Offers',
          'coupons': 'Coupons',
        }[section] ??
        section;
    final mutation = ref.watch(vendorMutationProvider('/records/$section'));
    return VendorScaffold(
      title: title,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            VendorHeading(title),
            if (['packages', 'items', 'offers', 'coupons'].contains(section))
              TextField(
                decoration: const InputDecoration(labelText: 'Search'),
                onSubmitted: (v) => setState(() {
                  search = v;
                  page = 1;
                }),
              ),
            if (['offers', 'coupons'].contains(section))
              FilledButton(
                onPressed: () => context.push('/vendor/$section/new'),
                child: Text('Add ${section == 'offers' ? 'offer' : 'coupon'}'),
              ),
            if (section == 'packages' || section == 'items')
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Open a service to add and manage its packages and items.',
                ),
              ),
            VendorMutationNotice(mutation),
            VendorAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (raw) {
                final d = VendorPage.fromJson(vendorObject(raw));
                return Column(
                  children: [
                    if (d.rows.isEmpty) vendorEmpty(),
                    for (final r in d.rows)
                      VendorPanel(
                        title: vendorText(
                          r['name'] ?? r['booking'] ?? r['reference'],
                        ),
                        children: [
                          if (r['status'] != null)
                            VendorBadge(vendorText(r['status'])),
                          for (final pair in const [
                            ('service', 'Service'),
                            ('reference', 'Reference'),
                            ('booking', 'Booking'),
                            ('method', 'Payment method'),
                            ('gateway', 'Gateway'),
                            ('currency', 'Currency'),
                            ('quantity', 'Quantity'),
                            ('unit', 'Unit'),
                            ('minimumGuests', 'Minimum guests'),
                            ('maximumGuests', 'Maximum guests'),
                            ('discount', 'Discount (%)'),
                            ('discountType', 'Discount type'),
                            ('discountValue', 'Discount value'),
                            ('used', 'Uses'),
                            ('usageLimit', 'Usage limit'),
                            ('description', 'Description'),
                          ])
                            if (r[pair.$1] != null)
                              vendorPair(pair.$2, r[pair.$1]),
                          for (final pair in const [
                            ('price', 'Price'),
                            ('finalPrice', 'Final price'),
                            ('amount', 'Amount'),
                            ('gross', 'Gross'),
                            ('commission', 'Platform commission'),
                            ('tax', 'Tax deduction'),
                            ('net', 'Net settlement'),
                          ])
                            if (r[pair.$1] != null)
                              vendorPair(pair.$2, vendorMoney(r[pair.$1])),
                          for (final pair in const [
                            ('createdAt', 'Created'),
                            ('paidAt', 'Paid'),
                            ('startDate', 'Start date'),
                            ('endDate', 'End date'),
                          ])
                            if (r[pair.$1] != null)
                              vendorPair(
                                pair.$2,
                                vendorDate(vendorText(r[pair.$1])),
                              ),
                          if (r['active'] != null)
                            VendorBadge(
                              vendorFlag(r['active']) ? 'Active' : 'Inactive',
                            ),
                          if (section == 'packages')
                            OutlinedButton(
                              onPressed: () => context.push(
                                '/vendor/packages/${r['id']}/edit',
                              ),
                              child: const Text('Edit package'),
                            ),
                          if (section == 'items')
                            OutlinedButton(
                              onPressed: () => context.push(
                                '/vendor/services/${r['serviceId']}',
                              ),
                              child: const Text('Open service'),
                            ),
                          if (['offers', 'coupons'].contains(section))
                            OutlinedButton(
                              onPressed: () => context.push(
                                '/vendor/$section/${r['id']}/edit',
                              ),
                              child: const Text('Edit'),
                            ),
                        ],
                      ),
                    VendorPager(
                      data: d,
                      change: (p) => setState(() => page = p),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class VendorSettingsScreen extends ConsumerWidget {
  const VendorSettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => VendorScaffold(
    title: 'Settings',
    restricted: true,
    child: ListView(
      padding: const EdgeInsets.all(21),
      children: [
        const VendorHeading('Account & business settings'),
        for (final link in const [
          ('Account Profile', '/vendor/profile'),
          ('Business Profile', '/vendor/business'),
          ('Verification', '/vendor/verification'),
          ('Notification preferences', '/vendor/notifications/settings'),
          ('Reset password', '/auth/forgot-password'),
          ('Terms & conditions', '/terms'),
          ('Privacy policy', '/privacy'),
          ('Logout & account', '/account'),
        ])
          ListTile(
            title: Text(link.$1),
            trailing: const Icon(AppIcons.arrow),
            onTap: () {
              if (link.$2 == '/account') {
                context.go(link.$2);
              } else {
                context.push(link.$2);
              }
            },
          ),
        const VendorPanel(
          title: 'Banking & payouts',
          children: [
            Text(
              'Payout destination changes and payout processing are managed by the platform. Contact support through the existing website for account verification assistance.',
            ),
          ],
        ),
      ],
    ),
  );
}

class VendorReviewsScreen extends ConsumerStatefulWidget {
  const VendorReviewsScreen({super.key});
  @override
  ConsumerState<VendorReviewsScreen> createState() => _ReviewsState();
}

class _ReviewsState extends ConsumerState<VendorReviewsScreen> {
  int page = 1, rating = 0;
  String search = '';
  @override
  Widget build(BuildContext context) {
    final provider = vendorDataProvider(
          vendorRead(
            '/reviews',
            query: {'page': page, 'rating': rating, 'q': search},
          ),
        ),
        summary = vendorDataProvider(vendorRead('/rating-summary'));
    final state = ref.watch(vendorMutationProvider('/reviews'));
    return VendorScaffold(
      title: 'Reviews',
      child: ListView(
        padding: const EdgeInsets.all(21),
        children: [
          const VendorHeading(
            'Reviews',
            description: 'Listen, respond and build lasting trust.',
          ),
          VendorAsync(
            value: ref.watch(summary),
            retry: () => ref.invalidate(summary),
            builder: (raw) {
              final s = vendorObject(raw);
              return VendorPanel(
                title: 'Overall rating',
                children: [
                  vendorPair('Average rating', s['averageRating']),
                  vendorPair('Vendor reviews', s['totalReviews']),
                  for (final r in vendorRows(s['distribution']))
                    vendorPair('${r['rating']} stars', r['count']),
                ],
              );
            },
          ),
          DropdownButtonFormField<int>(
            initialValue: rating,
            decoration: const InputDecoration(labelText: 'Rating'),
            items: [
              for (final r in [0, 1, 2, 3, 4, 5])
                DropdownMenuItem(
                  value: r,
                  child: Text(r == 0 ? 'All ratings' : '$r stars'),
                ),
            ],
            onChanged: (v) => setState(() {
              rating = v!;
              page = 1;
            }),
          ),
          TextField(
            decoration: const InputDecoration(labelText: 'Search reviews'),
            onSubmitted: (v) => setState(() {
              search = v;
              page = 1;
            }),
          ),
          VendorMutationNotice(state),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) {
              final d = VendorPage.fromJson(vendorObject(raw));
              return Column(
                children: [
                  if (d.rows.isEmpty) vendorEmpty(),
                  for (final r in d.rows)
                    VendorPanel(
                      title:
                          '${r['rating']} / 5 · ${vendorText(r['customer'])}',
                      children: [
                        Text(
                          vendorText(r['title']),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(vendorText(r['text'])),
                        vendorPair('Service', r['service']),
                        vendorPair(
                          'Date',
                          vendorDate(vendorText(r['createdAt'])),
                        ),
                        VendorBadge(vendorText(r['status'])),
                        if (r['response'] is Map)
                          vendorPair(
                            'Your response',
                            (r['response'] as Map)['text'],
                          ),
                        if (r['status'] == 'Approved' &&
                            (r['response'] as Map?)?['status'] != 'Hidden')
                          Wrap(
                            spacing: 7,
                            children: [
                              TextButton(
                                onPressed: state.busy || state.unknown
                                    ? null
                                    : () async {
                                        final response =
                                            await vendorReviewResponse(
                                              context,
                                              r['response'] is Map
                                                  ? vendorText(
                                                      (r['response']
                                                          as Map)['text'],
                                                    )
                                                  : '',
                                            );
                                        if (response == null) return;
                                        await ref
                                            .read(
                                              vendorMutationProvider('/reviews')
                                                  .notifier,
                                            )
                                            .run(
                                              '/reviews/${r['id']}/response',
                                              r['response'] == null
                                                  ? 'POST'
                                                  : 'PUT',
                                              {'text': response},
                                            );
                                      },
                                child: Text(
                                  r['response'] == null
                                      ? 'Respond'
                                      : 'Edit response',
                                ),
                              ),
                              if (r['response'] != null)
                                TextButton(
                                  onPressed: state.busy || state.unknown
                                      ? null
                                      : () async {
                                          final note = await vendorReason(
                                            context,
                                            'Delete your response?',
                                            required: false,
                                          );
                                          if (note != null) {
                                            await ref
                                                .read(
                                                  vendorMutationProvider(
                                                    '/reviews',
                                                  ).notifier,
                                                )
                                                .run(
                                                  '/reviews/${r['id']}/response',
                                                  'DELETE',
                                                  {},
                                                );
                                          }
                                        },
                                  child: const Text('Delete response'),
                                ),
                            ],
                          ),
                      ],
                    ),
                  VendorPager(data: d, change: (p) => setState(() => page = p)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

Future<String?> vendorReviewResponse(
  BuildContext context,
  String initial,
) async {
  var text = initial;
  final key = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Your response'),
      content: SingleChildScrollView(
        child: Form(
          key: key,
          child: TextFormField(
            initialValue: initial,
            minLines: 3,
            maxLines: 6,
            maxLength: 3000,
            onChanged: (v) => text = v.trim(),
            validator: (v) => (v ?? '').trim().length < 5
                ? 'Enter at least five characters'
                : null,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: () {
            if (key.currentState!.validate()) Navigator.pop(context, text);
          },
          child: const Text('Save response'),
        ),
      ],
    ),
  );
}
