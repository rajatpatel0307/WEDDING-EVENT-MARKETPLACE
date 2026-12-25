import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/vendor_theme.dart';
import '../../../core/theme/workspace_theme.dart';
import '../../../core/utils/money_value.dart';
import '../../../design_system/components/ui_components.dart';
import '../../../shared/widgets/workspace_widgets.dart';
import '../../auth/auth_ui.dart';
import '../vendor_workspace.dart';
import 'vendor_providers.dart';
import 'vendor_components.dart';
export 'vendor_components.dart';
export '../../../shared/widgets/workspace_widgets.dart'
    show workspaceDate, workspaceMoney, indiaToday, settleWorkspaceRefresh;
export '../../../core/theme/app_icons.dart';

const vendorLinks = [
  ('Dashboard', '/vendor/dashboard'),
  ('Business Profile', '/vendor/business'),
  ('Verification', '/vendor/verification'),
  ('Media Library', '/vendor/media'),
  ('All Services', '/vendor/services'),
  ('Service Packages', '/vendor/packages'),
  ('Service Items', '/vendor/items'),
  ('Calendar', '/vendor/calendar'),
  ('All Bookings', '/vendor/bookings'),
  ('Orders', '/vendor/orders'),
  ('Earnings', '/vendor/earnings'),
  ('Payouts', '/vendor/payouts'),
  ('Transactions', '/vendor/transactions'),
  ('Reviews', '/vendor/reviews'),
  ('Analytics', '/vendor/analytics'),
  ('Offers', '/vendor/offers'),
  ('Coupons', '/vendor/coupons'),
  ('Messages', '/vendor/chat'),
  ('Notifications', '/vendor/notifications'),
  ('Account Profile', '/vendor/profile'),
  ('Settings', '/vendor/settings'),
];

final vendorLifecycleProvider = Provider.autoDispose<void>((ref) {
  ref.watch(vendorIdentityProvider);
  final timer = Timer.periodic(const Duration(seconds: 30), (_) {
    ref.invalidate(vendorAccessProvider);
    unawaited(ref.read(authSessionProvider.notifier).refreshSession());
  });
  ref.onDispose(timer.cancel);
});

class VendorScaffold extends ConsumerWidget {
  const VendorScaffold({
    super.key,
    required this.title,
    required this.child,
    this.restricted = false,
    this.actions,
    this.verification = false,
  });
  final String title;
  final Widget child;
  final bool restricted;
  final List<Widget>? actions;
  final bool verification;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(vendorLifecycleProvider);
    final user = ref.watch(authSessionProvider).asData?.value;
    final access = ref.watch(vendorAccessProvider);
    final home = user?.vendor?.active == true &&
        user?.vendor?.verificationStatus == 'Approved'
        ? '/vendor/dashboard'
        : '/vendor/verification';
    final showBack =
        context.canPop() || GoRouterState.of(context).uri.path != home;
    return Theme(
      data: verification ? vendorVerificationTheme() : vendorTheme(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: -.2,
              ),
            ),
            automaticallyImplyLeading: false,
            leading: showBack
                ? BackButton(
                    onPressed: () async {
                      if (context.canPop()) {
                        await Navigator.of(context).maybePop();
                      } else {
                        context.go(home);
                      }
                    },
                  )
                : null,
            actions: [
              ...?actions,
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Vendor navigation',
                  icon: const Icon(AppIcons.menu),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
              ),
            ],
          ),
          endDrawer: _VendorDrawer(
            approved: access.asData?.value.approved == true,
            businessName: user?.vendor?.businessName ?? 'Your business',
          ),
          body: SafeArea(
            child: user?.role != 'Vendor'
                ? const Center(child: Text('A vendor account is required.'))
                : restricted
                ? child
                : access.when(
                    skipLoadingOnRefresh: false,
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => ErrorState(
                      error: e,
                      onRetry: () => ref.invalidate(vendorAccessProvider),
                    ),
                    data: (a) => a.approved
                        ? child
                        : Center(
                            child: Padding(
                              padding: const EdgeInsets.all(21),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  VendorBadge(a.status),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'An approved, active business is required for this workspace.',
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        context.go('/vendor/verification'),
                                    child: const Text('View verification'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _VendorDrawer extends StatelessWidget {
  const _VendorDrawer({required this.approved, required this.businessName});
  final bool approved;
  final String businessName;

  @override
  Widget build(BuildContext context) {
    final currentPath = GoRouterState.of(context).uri.path;
    final groups = [
      ('WORKSPACE', vendorLinks.sublist(0, 1)),
      ('BUSINESS & CATALOGUE', vendorLinks.sublist(1, 8)),
      ('BOOKINGS & FINANCE', vendorLinks.sublist(8, 13)),
      ('GROWTH & CONNECTIONS', vendorLinks.sublist(13, 19)),
      ('YOUR ACCOUNT', vendorLinks.sublist(19)),
    ];
    const icons = [
      AppIcons.grid,
      AppIcons.store,
      AppIcons.shield,
      AppIcons.image,
      AppIcons.services,
      AppIcons.layers,
      AppIcons.list,
      AppIcons.calendar,
      AppIcons.calendar,
      AppIcons.cart,
      AppIcons.money,
      AppIcons.money,
      AppIcons.document,
      AppIcons.star,
      AppIcons.timeline,
      AppIcons.gift,
      AppIcons.categories,
      AppIcons.chat,
      AppIcons.notification,
      AppIcons.user,
      AppIcons.filter,
    ];
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Image.asset(
                      AppAssets.logo,
                      height: 40,
                      semanticLabel: 'MarryNest',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close navigation',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(AppIcons.close, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 24),
            VendorSurface(
              child: Row(
                children: [
                  const VendorIconTile(AppIcons.store),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          businessName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Vendor workspace',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            for (final group in groups)
              if (group.$2.any(
                (link) =>
                    approved ||
                    [
                      '/vendor/profile',
                      '/vendor/verification',
                      '/vendor/settings',
                    ].contains(link.$2),
              )) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 24, 10, 8),
                  child: Text(
                    group.$1,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (final link in group.$2)
                  if (approved ||
                      [
                        '/vendor/profile',
                        '/vendor/verification',
                        '/vendor/settings',
                      ].contains(link.$2))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: ListTile(
                        selected:
                            currentPath == link.$2 ||
                            currentPath.startsWith('${link.$2}/'),
                        selectedTileColor: Theme.of(context)
                            .colorScheme
                            .primaryContainer,
                        leading: Icon(
                          icons[vendorLinks.indexOf(link)],
                          size: 18,
                        ),
                        title: Text(
                          link.$1,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(AppIcons.chevronRight, size: 14),
                        onTap: () {
                          Navigator.pop(context);
                          if (currentPath != link.$2) context.push(link.$2);
                        },
                      ),
                    ),
              ],
          ],
        ),
      ),
    );
  }
}

class VendorPanel extends StatelessWidget {
  const VendorPanel({
    super.key,
    required this.title,
    required this.children,
    this.icon,
    this.description,
  });
  final String title;
  final List<Widget> children;
  final IconData? icon;
  final String? description;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: VendorSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                VendorIconTile(icon!),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.25,
                      ),
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        description!,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.6,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (final entry in children.indexed) ...[
            if (entry.$1 > 0) const SizedBox(height: 10),
            entry.$2,
          ],
        ],
      ),
    ),
  );
}

class VendorBadge extends StatelessWidget {
  const VendorBadge(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final positive = [
          'Approved',
          'Active',
          'Paid',
          'Completed',
          'Delivered',
          'Published',
          'Available',
          'Confirmed',
          'Accepted',
        ].contains(status),
        pending = [
          'Pending',
          'Processing',
          'UnderReview',
          'PaymentPending',
        ].contains(status),
        negative = [
          'Rejected',
          'Cancelled',
          'Failed',
          'Blocked',
          'Out of stock',
        ].contains(status);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: positive
              ? WorkspaceColors.positive
              : pending
              ? WorkspaceColors.pending
              : negative
              ? WorkspaceColors.negative
              : VendorColors.tint,
        ),
        child: Text(
          status.isEmpty ? 'Unknown' : status,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            color: positive
                ? WorkspaceColors.positiveText
                : pending
                ? WorkspaceColors.pendingText
                : negative
                ? WorkspaceColors.negativeText
                : VendorColors.muted,
          ),
        ),
      ),
    );
  }
}

class VendorHeading extends StatelessWidget {
  const VendorHeading(
    this.title, {
    super.key,
    this.description = 'Your business, beautifully connected.',
  });
  final String title, description;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'YOUR BUSINESS, BEAUTIFULLY CONNECTED',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 29,
            height: 1.2,
            letterSpacing: -.9,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              height: 1.7,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ),
  );
}

class VendorAsync extends StatelessWidget {
  const VendorAsync({
    super.key,
    required this.value,
    required this.builder,
    required this.retry,
  });
  final AsyncValue<Object?> value;
  final Widget Function(Object?) builder;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => value.when(
    skipLoadingOnRefresh: false,
    loading: () => const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator()),
    ),
    error: (e, _) => ErrorState(error: e, onRetry: retry),
    data: builder,
  );
}

Widget vendorPair(String label, Object? value) => LayoutBuilder(
  builder: (context, constraints) {
    final labelWidget = Text(
      label,
      style: TextStyle(
        fontSize: 11,
        height: 1.6,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    final text = value == null || '$value'.isEmpty ? 'Unavailable' : '$value';
    final stacked =
        constraints.maxWidth < 260 ||
        MediaQuery.textScalerOf(context).scale(12) > 18;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelWidget,
                const SizedBox(height: 3),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: labelWidget),
                const SizedBox(width: 16),
                Expanded(
                  flex: 3,
                  child: Text(
                    text,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
    );
  },
);
String vendorMoney(Object? value) => workspaceMoney(MoneyValue.parse(value));
String vendorDate(Object? value) => workspaceDate(vendorDay(value));
Widget vendorEmpty([
  String text = 'Your records will appear here as your business grows.',
]) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 12),
  child: VendorEmptyState(message: text),
);

class VendorPager extends StatelessWidget {
  const VendorPager({super.key, required this.data, required this.change});
  final VendorPage data;
  final void Function(int) change;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 10,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      TextButton(
        onPressed: data.page > 1 ? () => change(data.page - 1) : null,
        child: const Text('Previous'),
      ),
      Text('Page ${data.page} · ${data.total} records'),
      TextButton(
        onPressed: data.hasMore ? () => change(data.page + 1) : null,
        child: const Text('Next'),
      ),
    ],
  );
}

class VendorMutationNotice extends StatelessWidget {
  const VendorMutationNotice(this.state, {super.key});
  final VendorMutationState state;
  @override
  Widget build(BuildContext context) => state.message.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(
              '${state.message}${state.conflict ? ' Refresh and review the current record before saving again.' : ''}${state.unknown ? ' Submission is locked because the result is unknown. Review the shared records or contact support before creating another request.' : ''}',
            ),
          ),
        );
}

TextFormField vendorField(
  Map<String, dynamic> values,
  String key,
  String label, {
  bool required = false,
  bool number = false,
  bool integer = false,
  int lines = 1,
  int maxLength = 500,
  void Function()? changed,
  Key? fieldKey,
}) => TextFormField(
  key: fieldKey,
  initialValue: vendorText(values[key]),
  decoration: InputDecoration(labelText: label),
  maxLines: lines,
  maxLength: maxLength,
  keyboardType: number
      ? const TextInputType.numberWithOptions(decimal: true)
      : null,
  validator: (v) {
    if (required && (v ?? '').trim().isEmpty) return 'Required';
    if (number && (v ?? '').isNotEmpty) {
      final n = num.tryParse(v!);
      if (n == null ||
          !n.isFinite ||
          n < 0 ||
          (integer && n != n.roundToDouble())) {
        return integer
            ? 'Enter a whole number of zero or more'
            : 'Enter a valid positive amount';
      }
    }
    return null;
  },
  onChanged: (v) {
    values[key] = number
        ? (v.isEmpty
              ? null
              : integer
              ? int.tryParse(v)
              : num.tryParse(v))
        : v;
    changed?.call();
  },
);
Widget vendorSelect(
  Map<String, dynamic> values,
  String key,
  String label,
  List<String> options, {
  VoidCallback? changed,
}) => DropdownButtonFormField<String>(
  initialValue: options.contains(values[key]) ? values[key] as String : null,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final option in options)
      DropdownMenuItem(value: option, child: Text(option)),
  ],
  onChanged: (v) {
    values[key] = v;
    changed?.call();
  },
);

Future<String?> vendorReason(
  BuildContext context,
  String title, {
  bool required = true,
}) async {
  var text = '';
  final form = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Form(
          key: form,
          child: TextFormField(
            autofocus: true,
            maxLength: 1000,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Reason / note'),
            onChanged: (v) => text = v.trim(),
            validator: (v) => required && (v ?? '').trim().length < 3
                ? 'Enter at least three characters'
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
            if (form.currentState!.validate()) Navigator.pop(context, text);
          },
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
}

Widget vendorCoordinate(
  Map<String, dynamic> values,
  String key,
  String label,
  double limit,
) => TextFormField(
  initialValue: vendorText(values[key]),
  decoration: InputDecoration(labelText: label),
  keyboardType: const TextInputType.numberWithOptions(
    decimal: true,
    signed: true,
  ),
  validator: (v) {
    if ((v ?? '').trim().isEmpty) return null;
    final n = double.tryParse(v!);
    return n == null || !n.isFinite || n.abs() > limit
        ? 'Enter a coordinate between -$limit and $limit'
        : null;
  },
  onChanged: (v) => values[key] = v.trim().isEmpty ? null : double.tryParse(v),
);
Widget vendorCsvField(Map<String, dynamic> values, String key, String label) =>
    TextFormField(
      initialValue: (values[key] as List? ?? []).join(', '),
      decoration: InputDecoration(labelText: label),
      onChanged: (v) => values[key] = v
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList(),
    );

class VendorFormGuard extends StatefulWidget {
  const VendorFormGuard({
    super.key,
    required this.dirty,
    required this.busy,
    required this.child,
  });
  final bool dirty, busy;
  final Widget child;
  @override
  State<VendorFormGuard> createState() => _FormGuardState();
}

class _FormGuardState extends State<VendorFormGuard> {
  bool approved = false;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: (!widget.dirty || approved) && !widget.busy,
    onPopInvokedWithResult: (done, _) async {
      if (done || widget.busy) return;
      final answer = await vendorReason(
        context,
        'Discard unsaved changes?',
        required: false,
      );
      if (answer != null && context.mounted) {
        setState(() => approved = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted && context.canPop()) context.pop();
        });
      }
    },
    child: widget.child,
  );
}
