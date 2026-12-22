import 'package:material_ui/material_ui.dart';

/// Tailwind --spacing=.25rem, with frontend/index.html setting 1rem=14px.
abstract final class AppSpace {
  static const xs = 3.5, sm = 7.0, md = 14.0, lg = 21.0, xl = 28.0;
  static const section = 49.0; // py-14 on mobile.
  static const page = EdgeInsets.all(18); // DetailPage mobile px-[18px].
  static EdgeInsets home(double width) =>
      EdgeInsets.symmetric(horizontal: width * .06, vertical: section);
}

abstract final class AppBreakpoints {
  static const compact = 360.0, tablet = 767.0, desktop = 1180.0;
  static const contentWidth = 1320.0;
}
