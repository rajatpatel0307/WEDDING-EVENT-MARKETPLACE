import 'package:material_ui/material_ui.dart';

import '../presentation/app_feedback.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'app_radius.dart';

export 'app_colors.dart';
export 'app_typography.dart';
export 'app_spacing.dart';
export 'app_radius.dart';
export 'app_shadows.dart';
export 'app_icons.dart';
export 'app_assets.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.surface,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      secondary: AppColors.amber,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      error: AppColors.error,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppTypography.sans,
      splashFactory: NoSplash.splashFactory,
      scaffoldBackgroundColor: AppColors.background,
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: AppTypography.display.copyWith(
          fontSize: 40,
          height: 1.12,
          letterSpacing: -1.9,
        ),
        headlineMedium: AppTypography.display.copyWith(
          fontSize: 29,
          letterSpacing: -1,
        ),
        titleLarge: AppTypography.display.copyWith(
          fontSize: 25,
          letterSpacing: -.6,
        ),
        titleMedium: AppTypography.display.copyWith(fontSize: 21),
        titleSmall: base.textTheme.titleSmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(
          fontSize: 14,
          height: 1.6,
          color: AppColors.ink,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
          fontSize: 12,
          height: 1.9,
          color: AppColors.muted,
        ),
        bodySmall: base.textTheme.bodySmall?.copyWith(
          fontSize: 10,
          height: 1.6,
          color: AppColors.muted,
        ),
        labelLarge: base.textTheme.labelLarge?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        labelMedium: base.textTheme.labelMedium?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: base.textTheme.labelSmall?.copyWith(
          fontSize: 9,
          fontWeight: FontWeight.w500,
        ),
      ),
      iconTheme: const IconThemeData(size: 20, color: AppColors.ink),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.warmSurface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.serif,
          fontFamilyFallback: ['Gelasio'],
          fontSize: 25,
          color: AppColors.heading,
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: AppColors.homeBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.surface,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(44, 44),
          side: const BorderSide(color: AppColors.linkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        constraints: const BoxConstraints(minHeight: 44),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        hintStyle: const TextStyle(
          fontSize: 12,
          color: AppColors.authPlaceholder,
        ),
        labelStyle: const TextStyle(fontSize: 11, color: AppColors.authText),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: AppColors.fieldBorder),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: AppColors.fieldBorder),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: AppColors.fieldFocus),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: AppColors.errorBorder),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.transparent,
        selectedColor: AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        labelStyle: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 11,
          color: AppColors.muted,
        ),
        shape: const StadiumBorder(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.warmSurface,
        indicatorColor: AppColors.blush,
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 20,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontFamily: AppTypography.sans, fontSize: 10),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.warmSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.warmSurface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.photo),
      ),
      tooltipTheme: const TooltipThemeData(showDuration: appMessageDuration),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xFF473C3F),
        contentTextStyle: TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
