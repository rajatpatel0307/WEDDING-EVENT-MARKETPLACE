import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/workspace_theme.dart';
import '../../core/theme/vendor_theme.dart';
import '../../core/errors/customer_failure.dart';
import '../../core/utils/money_value.dart';
import '../../features/auth/auth_ui.dart';
import '../../design_system/components/ui_components.dart';
import 'customer_cart_action.dart';

String indiaToday() => DateFormat('yyyy-MM-dd')
    .format(DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)));
String workspaceDate(String? value) {
  if (value == null || value.isEmpty) return '—';
  final d = DateTime.tryParse(value);
  return d == null ? value : DateFormat('dd MMM yyyy').format(d);
}

String workspaceMoney(MoneyValue? amount) {
  if (amount == null) return 'Unavailable';
  final whole = NumberFormat.decimalPattern('en_IN')
      .format(amount.minor.abs() ~/ 100);
  return '${amount.minor < 0 ? '-' : ''}₹$whole.${(amount.minor.abs() % 100).toString().padLeft(2, '0')}';
}

String workspaceError(Object? error) => error is CustomerFailure
    ? error.message
    : 'Unable to complete this request. Please try again.';

Map<String, String> workspaceFieldErrors(Object? error) =>
    error is CustomerFailure ? error.fieldErrors : const {};

// The AsyncValue renders read failures. A pull-to-refresh should finish its
// indicator without forwarding the same failure as an unhandled future.
Future<void> settleWorkspaceRefresh(Future<Object?> request) async {
  try {
    await request;
  } catch (_) {
    /* Shown by WorkspaceAsync. */
  }
}

class WorkspaceScaffold extends ConsumerWidget {
  const WorkspaceScaffold({
    super.key,
    required this.title,
    required this.child,
    this.commerce = false,
    this.actions,
    this.bottom,
    this.allowVendor = false,
  });
  final String title;
  final Widget child;
  final bool commerce;
  final List<Widget>? actions;
  final Widget? bottom;
  final bool allowVendor;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final vendor = allowVendor && session.asData?.value?.role == 'Vendor';
    return Theme(
      data: vendor ? vendorTheme() : customerTheme(commerce: commerce),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(AppIcons.back),
              onPressed: () async {
                final handled = await Navigator.of(context).maybePop();
                if (!handled && context.mounted) {
                  context.go(vendor ? '/vendor' : '/account');
                }
              },
            ),
            title: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 15,
                color: commerce
                    ? WorkspaceColors.booking
                    : WorkspaceColors.primary,
              ),
            ),
            actions: [
              const CustomerCartAction(),
              ...?actions,
              Builder(
                builder: (context) => IconButton(
                  tooltip: vendor ? 'Vendor navigation' : 'Customer navigation',
                  icon: const Icon(AppIcons.menu),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
              ),
            ],
          ),
          endDrawer: Drawer(
            backgroundColor: Colors.white,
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
                  for (final link
                      in vendor
                          ? const [
                              ('Dashboard', '/vendor/dashboard'),
                              ('All Services', '/vendor/services'),
                              ('All Bookings', '/vendor/bookings'),
                              ('Orders', '/vendor/orders'),
                              ('Messages', '/vendor/chat'),
                              ('Notifications', '/vendor/notifications'),
                              ('Account Profile', '/vendor/profile'),
                            ]
                          : const [
                              ('Dashboard', '/customer/dashboard'),
                              ('My Events', '/events'),
                              ('My Bookings', '/bookings'),
                              ('My Cart', '/cart'),
                              ('My Orders', '/orders'),
                              ('Payments', '/payments'),
                              ('Refunds', '/refunds'),
                              ('Messages', '/chat'),
                              ('Notifications', '/notifications'),
                              ('Wishlist', '/wishlist'),
                              ('Addresses', '/addresses'),
                              ('My Profile', '/account'),
                              ('Explore services', '/explore'),
                            ])
                    ListTile(
                      title: Text(link.$1),
                      trailing: const Icon(AppIcons.arrow, size: 16),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(link.$2);
                      },
                    ),
                ],
              ),
            ),
          ),
          body: SafeArea(
            child: session.isLoading
                ? const LoadingIndicator(label: 'Loading your account…')
                : session.asData?.value?.role != 'Customer' &&
                      !(vendor &&
                          session.asData?.value?.vendor?.verificationStatus ==
                              'Approved' &&
                          session.asData?.value?.vendor?.active == true)
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('A customer account is required.'),
                        TextButton(
                          onPressed: () => context.push('/auth/login'),
                          child: const Text('Sign in'),
                        ),
                      ],
                    ),
                  )
                : child,
          ),
          bottomNavigationBar: bottom == null
              ? null
              : SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: WorkspaceColors.border),
                      ),
                    ),
                    child: bottom,
                  ),
                ),
        ),
      ),
    );
  }
}

class WorkspaceHeading extends StatelessWidget {
  const WorkspaceHeading(
    this.title, {
    super.key,
    this.description,
    this.eyebrow = 'YOUR CELEBRATION, BEAUTIFULLY PLANNED',
  });
  final String title, eyebrow;
  final String? description;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 21),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Theme.of(context).extension<VendorWorkspaceStyle>() != null &&
                  eyebrow == 'YOUR CELEBRATION, BEAUTIFULLY PLANNED'
              ? 'YOUR BUSINESS, BEAUTIFULLY CONNECTED'
              : eyebrow,
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 1.6,
            color: WorkspaceColors.eyebrow,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          title,
          style: Theme.of(context).extension<VendorWorkspaceStyle>() != null
              ? const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 29,
                  height: 1.2,
                  letterSpacing: -.9,
                  fontWeight: FontWeight.w600,
                )
              : AppTypography.display.copyWith(
                  fontSize: 30,
                  color: Theme.of(context).colorScheme.primary,
                ),
        ),
        if (description != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              description!,
              style: const TextStyle(fontSize: 12, height: 1.7),
            ),
          ),
      ],
    ),
  );
}

class WorkspacePanel extends StatelessWidget {
  const WorkspacePanel({super.key, required this.child, this.title});
  final Widget child;
  final String? title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 21),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style:
                    Theme.of(context).extension<VendorWorkspaceStyle>() != null
                    ? const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        height: 1.45,
                        letterSpacing: -.25,
                        fontWeight: FontWeight.w600,
                      )
                    : AppTypography.display.copyWith(
                        fontSize: 24,
                        color: Theme.of(context).colorScheme.primary,
                      ),
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    ),
  );
}

class WorkspaceStatus extends StatelessWidget {
  const WorkspaceStatus(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final positive = [
      'Approved',
      'Confirmed',
      'Completed',
      'Paid',
      'Success',
      'Accepted',
      'Delivered',
    ].contains(status);
    final negative = [
      'Rejected',
      'Cancelled',
      'Failed',
      'Suspended',
      'Blocked',
    ].contains(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: positive
            ? WorkspaceColors.positive
            : negative
            ? WorkspaceColors.negative
            : WorkspaceColors.pending,
        borderRadius: const BorderRadius.all(Radius.circular(5)),
      ),
      child: Text(
        status.isEmpty ? 'Unknown' : status,
        style: TextStyle(
          fontSize: 10,
          height: 1.5,
          color: positive
              ? WorkspaceColors.positiveText
              : negative
              ? WorkspaceColors.negativeText
              : WorkspaceColors.pendingText,
        ),
      ),
    );
  }
}

class WorkspaceAsync<T> extends StatelessWidget {
  const WorkspaceAsync({
    super.key,
    required this.value,
    required this.retry,
    required this.builder,
  });
  final AsyncValue<T> value;
  final VoidCallback retry;
  final Widget Function(T) builder;
  @override
  Widget build(BuildContext context) => value.when(
    loading: () => const LoadingIndicator(label: 'Loading your workspace…'),
    error: (error, _) => WorkspaceProblem(error: error, retry: retry),
    data: builder,
  );
}

class WorkspaceProblem extends StatelessWidget {
  const WorkspaceProblem({super.key, this.error, this.message, this.retry});
  final Object? error;
  final String? message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.errorSurface,
        border: Border.all(color: AppColors.errorBorder),
        borderRadius: AppRadius.control,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message ?? workspaceError(error),
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
          if (error is CustomerFailure &&
              (error as CustomerFailure).status == 401)
            TextButton(
              onPressed: () => context.push('/auth/login'),
              child: const Text('Sign in again'),
            )
          else if (retry != null)
            TextButton(onPressed: retry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

class WorkspaceField extends StatelessWidget {
  const WorkspaceField({
    super.key,
    required this.label,
    required this.controller,
    this.required = false,
    this.maxLength,
    this.keyboardType,
    this.lines = 1,
    this.validator,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
    this.errorText,
  });
  final String label;
  final TextEditingController controller;
  final bool required, readOnly;
  final int? maxLength;
  final int lines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final String? errorText;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 5),
        TextFormField(
          key: ValueKey(label),
          controller: controller,
          maxLength: maxLength,
          maxLines: lines,
          keyboardType: keyboardType,
          readOnly: readOnly,
          onTap: onTap,
          onChanged: onChanged,
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 13,
            height: 1.6,
          ),
          validator:
              validator ??
              (required
                  ? (v) => v == null || v.trim().isEmpty
                        ? '$label is required.'
                        : null
                  : null),
          decoration: InputDecoration(
            counterText: '',
            errorText: errorText,
            errorMaxLines: 3,
          ),
        ),
      ],
    ),
  );
}

class WorkspaceSelect extends StatelessWidget {
  const WorkspaceSelect({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.disabledValues = const {},
  });
  final String label, value;
  final List<(String, String)> items;
  final ValueChanged<String>? onChanged;
  final Set<String> disabledValues;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 5),
        DropdownButtonFormField<String>(
          key: ValueKey('$label:$value:${items.map((e) => e.$1).join()}'),
          initialValue: items.any((i) => i.$1 == value) ? value : null,
          isExpanded: true,
          selectedItemBuilder: (context) => [
            for (final item in items)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  item.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12,
            color: AppColors.ink,
          ),
          items: items
              .map(
                (i) => DropdownMenuItem(
                  value: i.$1,
                  enabled: !disabledValues.contains(i.$1),
                  child: Text(
                    i.$2,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged == null
              ? null
              : (v) {
                  if (v != null) onChanged!(v);
                },
        ),
      ],
    ),
  );
}

class WorkspacePagination extends StatelessWidget {
  const WorkspacePagination({
    super.key,
    required this.page,
    required this.hasMore,
    required this.onPage,
  });
  final int page;
  final bool hasMore;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 7,
    runSpacing: 7,
    children: [
      TextButton(
        onPressed: page > 1 ? () => onPage(page - 1) : null,
        child: const Text('Previous'),
      ),
      Text('Page $page'),
      TextButton(
        onPressed: hasMore ? () => onPage(page + 1) : null,
        child: const Text('Next'),
      ),
    ],
  );
}

class MoneyRow extends StatelessWidget {
  const MoneyRow(this.label, this.value, {super.key, this.emphasize = false});
  final String label;
  final MoneyValue? value;
  final bool emphasize;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 14),
        Flexible(
          child: Text(
            workspaceMoney(value),
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: emphasize ? 19 : 12,
              fontWeight: emphasize ? FontWeight.w600 : FontWeight.w500,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ],
    ),
  );
}

class UnsavedWorkspaceForm extends StatefulWidget {
  const UnsavedWorkspaceForm({
    super.key,
    required this.dirty,
    required this.busy,
    required this.child,
  });
  final bool dirty, busy;
  final Widget child;
  @override
  State<UnsavedWorkspaceForm> createState() => _UnsavedWorkspaceFormState();
}

class _UnsavedWorkspaceFormState extends State<UnsavedWorkspaceForm> {
  bool _discarded = false, _asking = false;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _discarded || (!widget.dirty && !widget.busy),
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop || widget.busy || _asking) return;
      _asking = true;
      final discard = await showConfirmationDialog(
        context,
        title: 'Discard changes?',
        message: 'Your unsaved changes will be lost.',
        confirmLabel: 'Discard',
      );
      _asking = false;
      if (discard && mounted) {
        setState(() => _discarded = true);
        await WidgetsBinding.instance.endOfFrame;
        if (context.mounted) {
          if (context.canPop()) {
            context.pop(result);
          } else {
            final vendor = GoRouterState.of(context).uri.path.startsWith('/vendor/');
            context.go(vendor ? '/vendor' : '/account');
          }
        }
      }
    },
    child: widget.child,
  );
}

Future<String?> pickWorkspaceDate(
  BuildContext context, {
  String? initial,
  bool future = true,
  String? firstDay,
  String? lastDay,
}) async {
  final today = DateTime.parse(indiaToday());
  final date = DateTime.tryParse(initial ?? '');
  var lower = future ? today : DateTime(1900);
  final configuredFirst = DateTime.tryParse(firstDay ?? '');
  if (configuredFirst != null && configuredFirst.isAfter(lower)) {
    lower = configuredFirst;
  }
  final upper = DateTime.tryParse(lastDay ?? '') ?? DateTime(2100);
  if (upper.isBefore(lower)) return null;
  final selected = await showDatePicker(
    context: context,
    initialDate: date == null || date.isBefore(lower)
        ? lower
        : date.isAfter(upper)
        ? upper
        : date,
    firstDate: lower,
    lastDate: upper,
  );
  return selected == null ? null : DateFormat('yyyy-MM-dd').format(selected);
}

Future<String?> pickWorkspaceTime(
  BuildContext context, {
  String? initial,
}) async {
  final parts = (initial ?? '').split(':');
  final time = await showTimePicker(
    context: context,
    initialTime: parts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 9,
            minute: int.tryParse(parts[1]) ?? 0,
          )
        : const TimeOfDay(hour: 9, minute: 0),
  );
  return time == null
      ? null
      : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}
