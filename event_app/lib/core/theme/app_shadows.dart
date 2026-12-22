import 'package:material_ui/material_ui.dart';

abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0456373E), offset: Offset(0, 4), blurRadius: 20),
  ];
  static const auth = [
    BoxShadow(color: Color(0x35241810), offset: Offset(0, 20), blurRadius: 80),
  ];
  static const button = [
    BoxShadow(color: Color(0x0A8C414E), offset: Offset(0, 3), blurRadius: 5),
  ];
}

abstract final class AppElevation {
  static const card = 0.0;
}
