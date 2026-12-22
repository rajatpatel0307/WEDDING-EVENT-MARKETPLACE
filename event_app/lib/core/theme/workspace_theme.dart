import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// CustomerLayout, CustomerDashboard, WorkspaceUI and booking/order page CSS.
abstract final class WorkspaceColors {
  static const background = Color(0xFFF6F8F7), ink = Color(0xFF2E4439);
  static const primary = Color(0xFF315642), heading = Color(0xFF2F4636);
  static const border = Color(0xFFE1E7DD), muted = Color(0xFF77816F);
  static const tint = Color(0xFFEDF2E6), eyebrow = Color(0xFF7C876F);
  static const booking = Color(0xFF873F52), bookingBorder = Color(0xFFE3CCD4);
  static const positive = Color(0xFFEDF5E4), positiveText = Color(0xFF7A9B5B);
  static const pending = Color(0xFFFBF6E8), pendingText = Color(0xFFB2A06A);
  static const negative = Color(0xFFFCF1E9), negativeText = Color(0xFFC08D78);
}

ThemeData customerTheme({bool commerce = false}) {
  final base = AppTheme.light,
      primary = commerce ? WorkspaceColors.booking : WorkspaceColors.primary;
  return base.copyWith(
    scaffoldBackgroundColor: commerce
        ? AppColors.background
        : WorkspaceColors.background,
    colorScheme: base.colorScheme.copyWith(primary: primary),
    textTheme: base.textTheme.apply(
      bodyColor: commerce ? AppColors.ink : WorkspaceColors.ink,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? primary.withValues(alpha: .12)
              : primary,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 11,
        ),
        side: BorderSide(
          color: commerce
              ? WorkspaceColors.bookingBorder
              : WorkspaceColors.border,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(44, 44),
      ),
    ),
    cardTheme: base.cardTheme.copyWith(
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.photo,
        side: BorderSide(
          color: commerce ? AppColors.homeBorder : WorkspaceColors.border,
        ),
      ),
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: Colors.white,
      foregroundColor: primary,
    ),
  );
}
