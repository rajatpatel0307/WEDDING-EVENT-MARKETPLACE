import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../vendor_workspace.dart';
import '../../auth/presentation/widgets/sign_out.dart';
import 'vendor_providers.dart';
import 'vendor_widgets.dart';

export 'vendor_dashboard.dart' show VendorDashboardScreen;
export 'vendor_dashboard_chart.dart' show VendorChart;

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
        padding: vendorPagePadding(context),
        children: [
          const VendorHeading(
            'Earnings',
            description: 'Your recorded booking payments, commissions and vendor payables.',
          ),
          ref
              .watch(vendorEarningsProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => VendorPanel(
                  title: 'Unable to load earnings',
                  icon: AppIcons.refresh,
                  children: [
                    const Text(
                      'Please try again to see your latest payment and payout records.',
                    ),
                    OutlinedButton(
                      onPressed: () => ref.invalidate(vendorEarningsProvider),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
                data: (d) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    VendorStatCard(
                      label: 'Approved available payables',
                      value: workspaceMoney(d.available),
                      icon: AppIcons.money,
                      featured: true,
                    ),
                    const SizedBox(height: 16),
                    VendorResponsiveGrid(
                      columns: 3,
                      children: [
                        for (final metric in [
                          ('Captured payments', d.captured, AppIcons.money),
                          ('Completed refunds', d.refunded, AppIcons.refresh),
                          (
                            'Platform commission',
                            d.commission,
                            AppIcons.document,
                          ),
                          ('On hold', d.held, AppIcons.lock),
                          (
                            'Processing payouts',
                            d.processing,
                            AppIcons.timeline,
                          ),
                          ('Paid payouts', d.paid, AppIcons.check),
                        ])
                          VendorStatCard(
                            label: metric.$1,
                            value: workspaceMoney(metric.$2),
                            icon: metric.$3,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    vendorPair('Failed payouts', d.failed),
                    const SizedBox(height: 20),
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
          VendorPanel(
            title: 'Financial records',
            icon: AppIcons.document,
            children: [
              for (final link in const [
                ('Transactions', 'transactions', AppIcons.document),
                ('Commission & settlements', 'settlements', AppIcons.money),
                ('Payout history', 'payouts', AppIcons.timeline),
              ])
                VendorNavigationRow(
                  title: link.$1,
                  icon: link.$3,
                  onTap: () => context.push('/vendor/${link.$2}'),
                ),
            ],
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
          padding: vendorPagePadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            VendorHeading(
              title,
              description:
                  {
                    'packages':
                        'Curated packages for the celebrations you serve.',
                    'items': 'Keep your service items and pricing organised.',
                    'revenue': 'Track your commissions and settlement records.',
                    'payouts': 'Follow the status of your recorded payouts.',
                    'transactions': 'Your payment activity, clearly organised.',
                    'offers': 'Manage the offers available on your services.',
                    'coupons': 'Create and manage your promotional codes.',
                  }[section] ??
                  'Your business records, in one place.',
            ),
            if (['packages', 'items', 'offers', 'coupons'].contains(section))
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search',
                  prefixIcon: Icon(AppIcons.search),
                ),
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

class VendorSettingsScreen extends ConsumerStatefulWidget {
  const VendorSettingsScreen({super.key});
  @override
  ConsumerState<VendorSettingsScreen> createState() => _VendorSettingsState();
}

class _VendorSettingsState extends ConsumerState<VendorSettingsScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await confirmSignOut(context, ref);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) => VendorScaffold(
    title: 'Settings',
    restricted: true,
    child: ListView(
      padding: vendorPagePadding(context),
      children: [
        const VendorHeading(
          'Account & business settings',
          description: 'Your details, preferences and business essentials.',
        ),
        for (final group in const [
          (
            'Your workspace',
            [
              (
                'Account Profile',
                '/vendor/profile',
                AppIcons.user,
                'Personal details and contact information',
              ),
              (
                'Business Profile',
                '/vendor/business',
                AppIcons.store,
                'Your business identity and locations',
              ),
              (
                'Verification',
                '/vendor/verification',
                AppIcons.shield,
                'Documents and application status',
              ),
            ],
          ),
          (
            'Preferences & security',
            [
              (
                'Notification preferences',
                '/vendor/notifications/settings',
                AppIcons.notification,
                'Choose the updates you receive',
              ),
              (
                'Reset password',
                '/vendor/forgot-password',
                AppIcons.lock,
                'Manage access to your account',
              ),
            ],
          ),
          (
            'Help & information',
            [
              (
                'Terms & conditions',
                '/vendor/terms',
                AppIcons.document,
                'Platform terms of service',
              ),
              (
                'Privacy policy',
                '/vendor/privacy',
                AppIcons.shield,
                'How your information is handled',
              ),
            ],
          ),
        ])
          VendorPanel(
            title: group.$1,
            children: [
              for (final link in group.$2)
                VendorNavigationRow(
                  title: link.$1,
                  subtitle: link.$4,
                  icon: link.$3,
                  onTap: () => context.push(link.$2),
                ),
            ],
          ),
        VendorNavigationRow(
          title: _signingOut ? 'Signing out…' : 'Logout',
          icon: AppIcons.logout,
          onTap: _signOut,
        ),
        const VendorPanel(
          title: 'Banking & payouts',
          icon: AppIcons.money,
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
        padding: vendorPagePadding(context),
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
                icon: AppIcons.star,
                children: [
                  VendorResponsiveGrid(
                    children: [
                      VendorStatCard(
                        label: 'Average rating',
                        value: vendorText(s['averageRating']).isEmpty
                            ? 'Unavailable'
                            : vendorText(s['averageRating']),
                        icon: AppIcons.star,
                      ),
                      VendorStatCard(
                        label: 'Vendor reviews',
                        value: vendorText(s['totalReviews']).isEmpty
                            ? 'Unavailable'
                            : vendorText(s['totalReviews']),
                        icon: AppIcons.users,
                      ),
                    ],
                  ),
                  for (final r in vendorRows(s['distribution']))
                    Semantics(
                      label: '${r['rating']} stars: ${r['count']} reviews',
                      child: Row(
                        children: [
                          Text(
                            '${r['rating']} ★',
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                minHeight: 6,
                                value:
                                    (num.tryParse('${s['totalReviews']}') ??
                                            0) >
                                        0
                                    ? ((num.tryParse('${r['count']}') ?? 0) /
                                              num.parse('${s['totalReviews']}'))
                                          .clamp(0, 1)
                                          .toDouble()
                                    : 0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            vendorText(r['count']),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search reviews',
              prefixIcon: Icon(AppIcons.search),
            ),
            onSubmitted: (v) => setState(() {
              search = v;
              page = 1;
            }),
          ),
          const SizedBox(height: 16),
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
