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
    return Theme(
      data: verification ? vendorVerificationTheme() : vendorTheme(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            leading: BackButton(
              onPressed: () async {
                if (context.canPop()) {
                  await Navigator.of(context).maybePop();
                } else {
                  context.go('/account');
                }
              },
            ),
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
          endDrawer: Drawer(
            child: SafeArea(
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(21),
                    child: Image.asset(
                      AppAssets.logo,
                      height: 60,
                      semanticLabel: 'MarryNest',
                    ),
                  ),
                  for (final link in vendorLinks)
                    if (access.asData?.value.approved == true ||
                        [
                          '/vendor/profile',
                          '/vendor/verification',
                          '/vendor/settings',
                        ].contains(link.$2))
                      ListTile(
                        title: Text(link.$1),
                        onTap: () {
                          Navigator.pop(context);
                          context.push(link.$2);
                        },
                      ),
                  ListTile(
                    title: const Text('My Account'),
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/account');
                    },
                  ),
                ],
              ),
            ),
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

class VendorPanel extends StatelessWidget {
  const VendorPanel({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          ...children,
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
          borderRadius: BorderRadius.circular(5),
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
    padding: const EdgeInsets.only(bottom: 21),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'YOUR BUSINESS, BEAUTIFULLY CONNECTED',
          style: TextStyle(
            fontSize: 9,
            letterSpacing: 1.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          title,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 7),
        Text(description),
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

Widget vendorPair(String label, Object? value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 5),
  child: Wrap(
    spacing: 14,
    runSpacing: 4,
    children: [
      Text(label, style: const TextStyle(color: VendorColors.muted)),
      Text(value == null || '$value'.isEmpty ? 'Unavailable' : '$value'),
    ],
  ),
);
String vendorMoney(Object? value) => workspaceMoney(MoneyValue.parse(value));
String vendorDate(Object? value) => workspaceDate(vendorDay(value));
Widget vendorEmpty([
  String text = 'Your records will appear here as your business grows.',
]) => Padding(
  padding: const EdgeInsets.all(24),
  child: Text(text, textAlign: TextAlign.center),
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
