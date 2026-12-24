import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/website_header.dart';

class AuthEntryScaffold extends StatelessWidget {
  const AuthEntryScaffold({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
    this.icon = AppIcons.flower,
  });

  final String eyebrow, title, subtitle;
  final Widget child;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    final formTheme = theme.copyWith(
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: const Color(0xFFFCFAF9),
        constraints: const BoxConstraints(minHeight: 52),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        hintStyle: const TextStyle(
          fontSize: 13,
          color: AppColors.authPlaceholder,
        ),
        border: border(AppColors.fieldBorder),
        enabledBorder: border(AppColors.fieldBorder),
        disabledBorder: border(AppColors.fieldBorder),
        focusedBorder: border(AppColors.primary, 1.5),
        errorBorder: border(AppColors.errorBorder),
        focusedErrorBorder: border(AppColors.error, 1.5),
      ),
      checkboxTheme: theme.checkboxTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const WebsiteHeader(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, bounds) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: bounds.maxHeight),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 540),
                          child: Theme(
                            data: formTheme,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) => Opacity(
                                opacity: value,
                                child: Transform.translate(
                                  offset: Offset(0, 8 * (1 - value)),
                                  child: child,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: AppColors.homeBorder,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.heading.withValues(
                                            alpha: .045,
                                          ),
                                          blurRadius: 24,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _EntryHeading(
                                          eyebrow: eyebrow,
                                          title: title,
                                          subtitle: subtitle,
                                          icon: icon,
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: DefaultTextStyle.merge(
                                            style: const TextStyle(
                                              fontSize: 13,
                                              height: 1.5,
                                              color: AppColors.authText,
                                            ),
                                            child: child,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        AppIcons.shield,
                                        size: 14,
                                        color: AppColors.muted,
                                      ),
                                      SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Your information is private and protected',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryHeading extends StatelessWidget {
  const _EntryHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String eyebrow, title, subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.cta, Color(0xFF291A24)],
      ),
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: .1,
            child: Image.asset(
              AppAssets.weddingGarden,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              cacheWidth: 800,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 15, color: AppColors.ctaAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      eyebrow,
                      style: const TextStyle(
                        fontSize: 8,
                        height: 1.8,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ctaAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.display.copyWith(
                    fontSize: 29,
                    height: 1.15,
                    letterSpacing: -.7,
                    color: AppColors.ctaText,
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.6,
                  color: Color(0xFFEBDDE2),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class AuthEntrySection extends StatelessWidget {
  const AuthEntrySection({super.key, required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 16),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.heading,
            ),
          ),
        ),
      ],
    ),
  );
}

class AuthRoleSelector extends StatelessWidget {
  const AuthRoleSelector({
    super.key,
    required this.vendor,
    required this.onChanged,
  });
  final bool vendor;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final stacked =
          bounds.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(12) > 18;
      final choices = [
        for (final choice in [false, true])
          Semantics(
            selected: vendor == choice,
            child: OutlinedButton(
              onPressed: onChanged == null ? null : () => onChanged!(choice),
              style: OutlinedButton.styleFrom(
                backgroundColor: vendor == choice
                    ? AppColors.authRoleSelected
                    : AppColors.surface,
                foregroundColor: vendor == choice
                    ? AppColors.authLink
                    : AppColors.muted,
                side: BorderSide(
                  color: vendor == choice
                      ? AppColors.authRoleBorder
                      : AppColors.fieldBorder,
                  width: vendor == choice ? 1.5 : 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(12),
              ),
              child: Row(
                children: [
                  Icon(choice ? AppIcons.store : AppIcons.heart, size: 20),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choice ? 'Vendor' : 'Customer',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          choice
                              ? 'Offer your services'
                              : 'Plan your celebration',
                          style: const TextStyle(fontSize: 9, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  if (vendor == choice) const Icon(AppIcons.check, size: 15),
                ],
              ),
            ),
          ),
      ];
      return stacked
          ? Column(
              children: [choices[0], const SizedBox(height: 10), choices[1]],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: choices[0]),
                  const SizedBox(width: 10),
                  Expanded(child: choices[1]),
                ],
              ),
            );
    },
  );
}
