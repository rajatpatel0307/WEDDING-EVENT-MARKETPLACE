import 'package:material_ui/material_ui.dart';

const appMessageDuration = Duration(seconds: 5);

/// Temporary app feedback, including messages with an optional action.
class AppSnackBar extends SnackBar {
  const AppSnackBar({super.key, required super.content, super.action})
    : super(duration: appMessageDuration, persist: false);
}
