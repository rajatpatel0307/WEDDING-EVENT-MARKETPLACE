import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/errors/api_exception.dart';
import '../../core/presentation/app_feedback.dart';

import 'package:event_app/design_system/theme/app_theme.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: loading ? null : onPressed,
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.sm,
      children: [
        if (loading)
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        if (icon != null && !loading) Icon(icon, size: 20),
        Text(label, textAlign: TextAlign.center),
      ],
    ),
  );
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, this.onPressed});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    child: Text(label, textAlign: TextAlign.center),
  );
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.onChanged,
    this.prefixIcon,
    this.maxLength,
    this.keyboardType,
    this.inputFormatters,
  });
  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final IconData? prefixIcon;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    maxLength: maxLength,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    decoration: InputDecoration(
      labelText: label,
      counterText: '',
      prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
    ),
  );
}

class MarketplaceSearchBar extends StatelessWidget {
  const MarketplaceSearchBar({
    super.key,
    this.controller,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
  });
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    onTap: onTap,
    readOnly: readOnly,
    maxLength: 200,
    textInputAction: TextInputAction.search,
    decoration: const InputDecoration(
      hintText: 'Search venues, vendors…',
      counterText: '',
      prefixIcon: Icon(AppIcons.search),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.eyebrow,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String? eyebrow, actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.lg, bottom: AppSpace.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Text(
              eyebrow!.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AppColors.muted, letterSpacing: 1.5),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            if (onAction != null)
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel ?? 'View all'),
              ),
          ],
        ),
      ],
    ),
  );
}

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.label = 'Loading MarryNest'});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpace.page,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(semanticsLabel: label),
          const SizedBox(height: AppSpace.md),
          Text(label),
        ],
      ),
    ),
  );
}

class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({super.key, this.count = 3});
  final int count;
  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  // CollectionState.jsx / tailwind.css: mp-shimmer, 1.8 seconds.
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled) {
      _motion.repeat();
    } else {
      _motion.stop();
      _motion.value = 0;
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading marketplace listings',
    child: ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, child) => Column(
          children: List.generate(
            widget.count,
            (_) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.md),
              child: Container(
                height: 260,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1 - 4 * _motion.value, -.3),
                    end: Alignment(3 - 4 * _motion.value, .3),
                    colors: [
                      AppColors.skeleton,
                      AppColors.skeletonHighlight,
                      AppColors.skeleton,
                    ],
                    stops: [.2, .4, .6],
                  ),
                  borderRadius: const BorderRadius.all(Radius.circular(7)),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = AppIcons.flower,
    this.action,
  });
  final String title, message;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 210),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
    decoration: BoxDecoration(
      color: const Color(0xFFF6F0E9).withValues(alpha: .5),
      border: Border.all(color: const Color(0xFFD9C9BF)),
      borderRadius: AppRadius.control,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 23, color: const Color(0xFF9D726B)),
            const SizedBox(height: AppSpace.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.display.copyWith(fontSize: 23),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(message, textAlign: TextAlign.center),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.lg),
                child: action,
              ),
          ],
        ),
      ),
    ),
  );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(
    title: 'A little pause in the planning.',
    icon: AppIcons.refresh,
    message: error is ApiException
        ? (error as ApiException).message
        : 'We couldn’t load this collection. Please try again.',
    action: RetryButton(onPressed: onRetry),
  );
}

class RetryButton extends StatelessWidget {
  const RetryButton({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) =>
      SecondaryButton(label: 'Try again', onPressed: onPressed);
}

class MarryNestAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MarryNestAppBar({super.key, this.title = 'MarryNest', this.actions});
  final String title;
  final List<Widget>? actions;
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) =>
      AppBar(title: Text(title), actions: actions);
}

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    super.key,
    required this.index,
    required this.onSelected,
  });
  final int index;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: index,
    onDestinationSelected: onSelected,
    destinations: const [
      NavigationDestination(
        icon: Icon(AppIcons.home),
        selectedIcon: Icon(AppIcons.home),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(AppIcons.explore),
        selectedIcon: Icon(AppIcons.explore),
        label: 'Explore',
      ),
      NavigationDestination(icon: Icon(AppIcons.calendar), label: 'Bookings'),
      NavigationDestination(icon: Icon(AppIcons.chat), label: 'Chat'),
      NavigationDestination(icon: Icon(AppIcons.user), label: 'Account'),
    ],
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, this.positive = false});
  final String label;
  final bool positive;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: positive
          ? AppColors.positiveSurface
          : AppColors.blush.withValues(alpha: .5),
      borderRadius: AppRadius.control,
    ),
    child: Text(
      label,
      style: TextStyle(
        color: positive ? AppColors.positiveText : AppColors.primary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

Future<bool> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;
void showAppSnackbar(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(AppSnackBar(content: Text(message)));

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppBreakpoints.contentWidth),
      child: child,
    ),
  );
}
