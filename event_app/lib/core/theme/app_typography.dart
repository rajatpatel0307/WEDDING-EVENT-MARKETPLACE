import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  // Georgia is a system font on iOS. Gelasio is the licensed Android fallback;
  // the website does not supply a redistributable Georgia font file.
  static const serif = 'Georgia';
  static const sans = 'Inter';
  static const display = TextStyle(
    fontFamily: serif,
    fontFamilyFallback: ['Gelasio', 'Times New Roman', 'serif'],
    fontWeight: FontWeight.w400,
    color: AppColors.heading,
    height: 1.2,
  );
  static const hero = 40.0, section = 29.0, authHeading = 28.0;
  static const body = 12.0, label = 11.0, eyebrow = 9.0;
  static const cardTitle =
      12.25; // text-sm: .875rem at the website's 14px root.
}
