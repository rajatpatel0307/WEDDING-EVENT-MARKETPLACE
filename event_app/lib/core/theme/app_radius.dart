import 'package:material_ui/material_ui.dart';

abstract final class AppRadius {
  static const card = BorderRadius.all(Radius.circular(10.5)); // rounded-xl.
  static const control = BorderRadius.all(Radius.circular(6)); // FormControls.
  static const photo = BorderRadius.all(Radius.circular(14)); // rounded-2xl.
  static const auth = BorderRadius.all(Radius.circular(20));
  static const otp = BorderRadius.all(Radius.circular(7));
  static const authIcon = BorderRadius.all(Radius.circular(13));
  static const pill = BorderRadius.all(Radius.circular(999));
}
