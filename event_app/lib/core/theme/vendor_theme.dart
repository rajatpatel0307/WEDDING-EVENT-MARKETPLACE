import 'package:material_ui/material_ui.dart';

import 'workspace_theme.dart';

/// React VendorLayout / WorkspaceUI / VendorBusinessPage, source-derived.
abstract final class VendorColors {
  static const primary = Color(0xFF386348), background = Color(0xFFF7F9F3);
  static const ink = Color(0xFF2B4638), border = Color(0xFFE4EADE);
  static const muted = Color(0xFF738567), tint = Color(0xFFF0F5E9);
  static const chart = Color(0xFF547C5B), chartSecondary = Color(0xFFD8C291);
}

/// Lets shared communication screens inherit the vendor presentation only.
class VendorWorkspaceStyle extends ThemeExtension<VendorWorkspaceStyle> {
  const VendorWorkspaceStyle();
  @override
  VendorWorkspaceStyle copyWith() => this;
  @override
  VendorWorkspaceStyle lerp(covariant VendorWorkspaceStyle? other, double t) =>
      this;
}

ThemeData vendorTheme() {
  final base = customerTheme();
  return base.copyWith(
    extensions: [...base.extensions.values, const VendorWorkspaceStyle()],
    scaffoldBackgroundColor: VendorColors.background,
    colorScheme: base.colorScheme.copyWith(
      primary: VendorColors.primary,
      primaryContainer: VendorColors.tint,
      onPrimaryContainer: VendorColors.primary,
      secondaryContainer: VendorColors.tint,
      onSecondaryContainer: VendorColors.primary,
      onSurfaceVariant: VendorColors.muted,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: VendorColors.ink,
      displayColor: VendorColors.ink,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      titleTextStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: VendorColors.ink,
      ),
      foregroundColor: VendorColors.primary,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.copyWith(
        minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.copyWith(
        minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    listTileTheme: base.listTileTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      iconColor: VendorColors.primary,
      titleTextStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: VendorColors.ink,
      ),
      subtitleTextStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        height: 1.7,
        color: VendorColors.muted,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: const BorderSide(color: VendorColors.border),
      selectedColor: VendorColors.tint,
      backgroundColor: Colors.white,
      labelStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: VendorColors.primary,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: VendorColors.border,
      thickness: 1,
      space: 24,
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VendorColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VendorColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VendorColors.primary),
      ),
      labelStyle: const TextStyle(
        fontFamily: 'Inter',
        color: VendorColors.muted,
        fontSize: 12,
      ),
      floatingLabelStyle: const TextStyle(
        fontFamily: 'Inter',
        color: VendorColors.primary,
        fontSize: 12,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: VendorColors.primary,
      linearTrackColor: VendorColors.tint,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: VendorColors.tint,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontFamily: 'Inter', fontSize: 10, color: VendorColors.ink),
      ),
      iconTheme: const WidgetStatePropertyAll(
        IconThemeData(color: VendorColors.primary),
      ),
    ),
    cardTheme: base.cardTheme.copyWith(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: VendorColors.border),
      ),
    ),
  );
}

/// VendorOnboardingPage has its own existing rose/stone section styling.
/// These colors are verified in that React page, not a new vendor identity.
ThemeData vendorVerificationTheme() {
  final base = vendorTheme();
  const primary = Color(0xFF8C414E),
      ink = Color(0xFF46363A),
      muted = Color(0xFF7D646E),
      border = Color(0xFFE9E1E4),
      tint = Color(0xFFFCF4F6);
  return base.copyWith(
    scaffoldBackgroundColor: const Color(0xFFFAF8F6),
    colorScheme: base.colorScheme.copyWith(
      primary: primary,
      onSurface: ink,
      onSurfaceVariant: muted,
      primaryContainer: tint,
    ),
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    appBarTheme: base.appBarTheme.copyWith(
      foregroundColor: primary,
      titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(color: ink),
    ),
    dividerTheme: base.dividerTheme.copyWith(color: border),
    chipTheme: base.chipTheme.copyWith(
      side: const BorderSide(color: border),
      selectedColor: tint,
      labelStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: primary,
      ),
    ),
    listTileTheme: base.listTileTheme.copyWith(
      iconColor: primary,
      titleTextStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      subtitleTextStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        height: 1.7,
        color: muted,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.merge(
        FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(44, 44),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.merge(
        OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: border),
          minimumSize: const Size(44, 44),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(44, 44),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary),
      ),
      labelStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        color: muted,
      ),
      floatingLabelStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        color: primary,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: tint,
    ),
    cardTheme: base.cardTheme.copyWith(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFEEE4E5)),
      ),
    ),
  );
}
