import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/vendor_theme.dart';
import '../vendor_workspace.dart';
import 'vendor_providers.dart';
import 'vendor_dashboard_chart.dart';
import 'vendor_widgets.dart';

class VendorDashboardScreen extends ConsumerStatefulWidget {
  const VendorDashboardScreen({super.key, this.analytics = false});
  final bool analytics;

  @override
  ConsumerState<VendorDashboardScreen> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<VendorDashboardScreen> {
  String period = 'monthly';
  DateTimeRange? range;

  Future<void> _pickDates(BuildContext context) async {
    final today = DateTime.parse(indiaToday());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 10, 12, 31),
      currentDate: today,
      initialDateRange: range,
      helpText: 'Custom reporting dates',
      saveText: 'Apply dates',
      builder: (context, child) => Theme(data: vendorTheme(), child: child!),
    );
    if (picked != null && mounted) setState(() => range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final query = (
      period: period,
      from: range == null ? '' : DateFormat('yyyy-MM-dd').format(range!.start),
      to: range == null ? '' : DateFormat('yyyy-MM-dd').format(range!.end),
    );
    final provider = vendorDashboardProvider(query);
    return VendorScaffold(
      title: widget.analytics ? 'Analytics' : 'Dashboard',
      child: Builder(
        builder: (context) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(provider);
            ref.invalidate(vendorAccessProvider);
            await settleWorkspaceRefresh(ref.read(provider.future));
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'YOUR BUSINESS, BEAUTIFULLY CONNECTED',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                          color: VendorColors.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.analytics
                            ? 'Business analytics'
                            : 'Your business,\nat a glance.',
                        style: const TextStyle(
                          fontSize: 30,
                          height: 1.18,
                          letterSpacing: -1,
                          fontWeight: FontWeight.w600,
                          color: VendorColors.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Services, bookings and earnings, in one place.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: VendorColors.muted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _DashboardSurface(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                for (final option in const [
                                  ('daily', 'Daily'),
                                  ('weekly', 'Weekly'),
                                  ('monthly', 'Monthly'),
                                ])
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: TextButton(
                                        style: TextButton.styleFrom(
                                          foregroundColor: period == option.$1
                                              ? Colors.white
                                              : VendorColors.muted,
                                          backgroundColor: period == option.$1
                                              ? VendorColors.primary
                                              : Colors.transparent,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                          ),
                                        ),
                                        onPressed: () =>
                                            setState(() => period = option.$1),
                                        child: Semantics(
                                          selected: period == option.$1,
                                          child: Text(
                                            option.$2,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Divider(
                                height: 12,
                                color: VendorColors.border,
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    onPressed: () => _pickDates(context),
                                    style: TextButton.styleFrom(
                                      alignment: Alignment.centerLeft,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          AppIcons.calendar,
                                          size: 16,
                                          color: VendorColors.primary,
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Text(
                                            range == null
                                                ? 'Custom date range'
                                                : '${DateFormat('d MMM yy').format(range!.start)} – ${DateFormat('d MMM yy').format(range!.end)}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: VendorColors.ink,
                                            ),
                                          ),
                                        ),
                                        if (range == null)
                                          const Icon(
                                            AppIcons.chevron,
                                            size: 14,
                                            color: VendorColors.muted,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (range != null)
                                  IconButton(
                                    tooltip: 'Clear custom dates',
                                    icon: const Icon(AppIcons.close, size: 16),
                                    onPressed: () =>
                                        setState(() => range = null),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      ref
                          .watch(provider)
                          .when(
                            skipLoadingOnRefresh: false,
                            loading: () => const _DashboardLoading(),
                            error: (_, _) => _DashboardSurface(
                              child: Column(
                                children: [
                                  const _DashboardEmpty(
                                    icon: AppIcons.refresh,
                                    title: 'Your overview couldn’t load',
                                    message: 'Please try again to see your latest business activity.',
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => ref.invalidate(provider),
                                    icon: const Icon(
                                      AppIcons.refresh,
                                      size: 16,
                                    ),
                                    label: const Text('Try again'),
                                  ),
                                ],
                              ),
                            ),
                            data: (data) => _DashboardContent(
                              data: data,
                              analytics: widget.analytics,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data, required this.analytics});
  final VendorDashboard data;
  final bool analytics;

  String value(String key) {
    if (const ['totalRevenue', 'pendingPayout'].contains(key)) {
      return vendorMoney(data.stats[key]);
    }
    final text = vendorText(data.stats[key]);
    return text.isEmpty ? 'Unavailable' : text;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _DashboardSectionTitle(
        'Business overview',
        subtitle: 'The numbers that keep you moving.',
      ),
      const SizedBox(height: 14),
      _DashboardGrid(
        children: [
          for (final metric in const [
            (
              'totalServices',
              'Total services',
              AppIcons.services,
              '/vendor/services',
            ),
            (
              'activeServices',
              'Active services',
              AppIcons.check,
              '/vendor/services',
            ),
            (
              'totalBookings',
              'Total bookings',
              AppIcons.calendar,
              '/vendor/bookings',
            ),
            (
              'upcomingBookings',
              'Upcoming bookings',
              AppIcons.timeline,
              '/vendor/bookings',
            ),
          ])
            _DashboardMetric(
              label: metric.$2,
              value: value(metric.$1),
              icon: metric.$3,
              path: metric.$4,
            ),
        ],
      ),
      const SizedBox(height: 26),
      _DashboardSurface(
        color: VendorColors.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _DashboardIcon(AppIcons.money, inverted: true),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Total revenue',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                IconButton(
                  tooltip: 'View earnings',
                  onPressed: () => context.push('/vendor/earnings'),
                  icon: const Icon(
                    AppIcons.arrow,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              value('totalRevenue'),
              style: const TextStyle(
                fontSize: 34,
                height: 1.2,
                letterSpacing: -1,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${vendorDate(data.from)} – ${vendorDate(data.to)}',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: .8),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Divider(
                height: 1,
                color: Colors.white.withValues(alpha: .2),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => context.push('/vendor/payouts'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pending payout',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: .8),
                        ),
                      ),
                      Text(
                        '${value('pendingPayout')}  ↗',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 26),
      const _DashboardSectionTitle('Quick actions'),
      const SizedBox(height: 14),
      _DashboardGrid(
        columns: 3,
        children: [
          for (final action in const [
            ('Add service', AppIcons.add, '/vendor/services/new'),
            ('Availability', AppIcons.calendar, '/vendor/calendar'),
            ('View orders', AppIcons.cart, '/vendor/orders'),
          ])
            _DashboardSurface(
              padding: EdgeInsets.zero,
              onTap: () => context.push(action.$3),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    _DashboardIcon(action.$2),
                    const SizedBox(height: 10),
                    Text(
                      action.$1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: VendorColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 26),
      _DashboardSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _DashboardSectionTitle(
              'Keep things moving',
              subtitle: 'Your requests and service approvals.',
            ),
            const SizedBox(height: 12),
            _DashboardActivity(
              icon: AppIcons.calendar,
              title: 'Booking requests',
              description: 'Review customer enquiries',
              value: value('bookingRequests'),
              path: '/vendor/bookings',
            ),
            const Divider(height: 20, color: VendorColors.border),
            _DashboardActivity(
              icon: AppIcons.shield,
              title: 'Pending approval',
              description: 'Services with our review team',
              value: value('pendingApproval'),
              path: '/vendor/services',
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      _DashboardTrends(data: data),
      const SizedBox(height: 18),
      _DashboardGrid(
        breakpoint: 720,
        children: [
          _DashboardBookings(
            title: 'Upcoming celebrations',
            rows: data.upcoming,
            upcoming: true,
          ),
          _DashboardBookings(
            title: 'Recent booking requests',
            rows: data.requests,
          ),
        ],
      ),
      const SizedBox(height: 18),
      _DashboardSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _DashboardSectionTitle(
              'A closer look',
              subtitle: 'Your performance and conversations.',
            ),
            const SizedBox(height: 14),
            for (final metric in const [
              (
                'completedBookings',
                'Completed bookings',
                AppIcons.check,
                '/vendor/bookings',
              ),
              (
                'averageRating',
                'Average rating',
                AppIcons.star,
                '/vendor/reviews',
              ),
              (
                'unreadMessages',
                'Unread messages',
                AppIcons.chat,
                '/vendor/chat',
              ),
              (
                'unreadNotifications',
                'Unread notifications',
                AppIcons.notification,
                '/vendor/notifications',
              ),
            ])
              _DashboardActivity(
                icon: metric.$3,
                title: metric.$2,
                value: value(metric.$1),
                path: metric.$4,
              ),
          ],
        ),
      ),
      if (analytics) ...[
        const SizedBox(height: 18),
        _DashboardGrid(
          breakpoint: 720,
          children: [
            for (final group in [
              ('Revenue by service', data.byService),
              ('Revenue by category', data.byCategory),
            ])
              _DashboardSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DashboardSectionTitle(group.$1),
                    if (group.$2.isEmpty)
                      const _DashboardEmpty(
                        icon: AppIcons.timeline,
                        title: 'Room to grow',
                        message:
                            'Revenue details will appear as payments come in.',
                      ),
                    for (final row in group.$2)
                      vendorPair(
                        vendorText(row['name']),
                        vendorMoney(row['amount']),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
      const SizedBox(height: 22),
      const Text(
        'Collections reflect successful INR payments.\nPull down anytime to refresh your overview.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 10, height: 1.7, color: VendorColors.muted),
      ),
    ],
  );
}

class _DashboardSurface extends StatelessWidget {
  const _DashboardSurface({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = Colors.white,
    this.onTap,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: VendorColors.ink.withValues(alpha: .025),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: color == Colors.white ? VendorColors.border : color,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    ),
  );
}

class _DashboardGrid extends StatelessWidget {
  const _DashboardGrid({
    required this.children,
    this.columns = 2,
    this.breakpoint = 0,
  });
  final List<Widget> children;
  final int columns;
  final double breakpoint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(12) > 19;
      final count =
          constraints.maxWidth < breakpoint ||
              (largeText && constraints.maxWidth < 600)
          ? 1
          : constraints.maxWidth >= 900 && columns == 2 && breakpoint == 0
          ? 4
          : columns;
      final width = (constraints.maxWidth - (count - 1) * 12) / count;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _DashboardSectionTitle extends StatelessWidget {
  const _DashboardSectionTitle(this.title, {this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          height: 1.4,
          letterSpacing: -.3,
          fontWeight: FontWeight.w600,
          color: VendorColors.ink,
        ),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 4),
        Text(
          subtitle!,
          style: const TextStyle(
            fontSize: 11,
            height: 1.6,
            color: VendorColors.muted,
          ),
        ),
      ],
    ],
  );
}

class _DashboardIcon extends StatelessWidget {
  const _DashboardIcon(this.icon, {this.inverted = false});
  final IconData icon;
  final bool inverted;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: inverted ? Colors.white.withValues(alpha: .12) : VendorColors.tint,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(
      icon,
      size: 18,
      color: inverted ? Colors.white : VendorColors.primary,
    ),
  );
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.path,
  });
  final String label, value, path;
  final IconData icon;

  @override
  Widget build(BuildContext context) => _DashboardSurface(
    padding: const EdgeInsets.all(16),
    onTap: () => context.push(path),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _DashboardIcon(icon),
            const Icon(AppIcons.arrow, size: 14, color: VendorColors.muted),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          value,
          style: const TextStyle(
            fontSize: 28,
            height: 1.2,
            letterSpacing: -.8,
            fontWeight: FontWeight.w600,
            color: VendorColors.ink,
          ),
        ),
        const SizedBox(height: 5),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.textScalerOf(context).scale(12) * 3,
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: VendorColors.muted,
            ),
          ),
        ),
      ],
    ),
  );
}

class _DashboardActivity extends StatelessWidget {
  const _DashboardActivity({
    required this.icon,
    required this.title,
    required this.value,
    required this.path,
    this.description,
  });
  final IconData icon;
  final String title, value, path;
  final String? description;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(10),
    onTap: () => context.push(path),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          _DashboardIcon(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: VendorColors.ink,
                  ),
                ),
                if (description != null)
                  Text(
                    description!,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.6,
                      color: VendorColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: VendorColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            AppIcons.chevronRight,
            size: 14,
            color: VendorColors.muted,
          ),
        ],
      ),
    ),
  );
}

class _DashboardTrends extends StatefulWidget {
  const _DashboardTrends({required this.data});
  final VendorDashboard data;

  @override
  State<_DashboardTrends> createState() => _DashboardTrendsState();
}

class _DashboardTrendsState extends State<_DashboardTrends> {
  String metric = 'revenue';

  @override
  Widget build(BuildContext context) {
    final hasActivity = widget.data.series.any(
      (row) => (num.tryParse('${row[metric]}') ?? 0) > 0,
    );
    return _DashboardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _DashboardSectionTitle(
            'Business performance',
            subtitle: 'A clearer view of your selected period.',
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tab in const [
                ('revenue', 'Revenue'),
                ('bookings', 'Bookings'),
              ])
                ChoiceChip(
                  label: Text(tab.$2),
                  selected: metric == tab.$1,
                  onSelected: (_) => setState(() => metric = tab.$1),
                  selectedColor: VendorColors.tint,
                  backgroundColor: Colors.white,
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    color: VendorColors.primary,
                  ),
                  side: const BorderSide(color: VendorColors.border),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (hasActivity)
            VendorChart(
              series: widget.data.series,
              keyName: metric,
              money: metric == 'revenue',
            )
          else
            _DashboardEmpty(
              icon: AppIcons.timeline,
              title: metric == 'revenue'
                  ? 'Your next chapter starts here'
                  : 'Space for more celebrations',
              message: metric == 'revenue'
                  ? 'Successful payments will bring this chart to life.'
                  : 'New bookings will appear in this reporting period.',
            ),
        ],
      ),
    );
  }
}

class _DashboardBookings extends StatelessWidget {
  const _DashboardBookings({
    required this.title,
    required this.rows,
    this.upcoming = false,
  });
  final String title;
  final List<Map<String, dynamic>> rows;
  final bool upcoming;

  @override
  Widget build(BuildContext context) => _DashboardSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DashboardSectionTitle(title),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          _DashboardEmpty(
            icon: upcoming ? AppIcons.calendar : AppIcons.check,
            title: upcoming ? 'Your calendar is open' : 'You’re all caught up',
            message: upcoming
                ? 'Your confirmed celebrations will appear here.'
                : 'New booking requests will be ready to review here.',
          ),
        for (final row in rows)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const _DashboardIcon(AppIcons.calendar),
            title: Text(
              vendorText(row['customer']).isEmpty
                  ? vendorText(row['number'])
                  : vendorText(row['customer']),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${vendorDate(row['eventDate'])}\n${vendorText(row['status'])}',
              style: const TextStyle(fontSize: 11, color: VendorColors.muted),
            ),
            trailing: const Icon(AppIcons.chevronRight, size: 16),
            onTap: () => context.push('/vendor/bookings/${row['id']}'),
          ),
        const Divider(height: 14, color: VendorColors.border),
        TextButton(
          onPressed: () =>
              context.push(upcoming ? '/vendor/calendar' : '/vendor/bookings'),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  upcoming ? 'View availability calendar' : 'Manage bookings',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(AppIcons.forward, size: 16),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DashboardEmpty extends StatelessWidget {
  const _DashboardEmpty({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title, message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
    child: Column(
      children: [
        _DashboardIcon(icon),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: VendorColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            height: 1.7,
            color: VendorColors.muted,
          ),
        ),
      ],
    ),
  );
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading your business overview',
    liveRegion: true,
    child: Column(
      children: [
        const LinearProgressIndicator(minHeight: 2),
        const SizedBox(height: 16),
        for (final height in [200.0, 140.0, 140.0])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _DashboardSurface(
              child: SizedBox(
                height: height,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Container(
                    width: 110,
                    height: 12,
                    decoration: BoxDecoration(
                      color: VendorColors.tint,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
