import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../design_system/components/ui_components.dart';
import '../viewmodels/session_controller.dart';

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final confirmed = await showConfirmationDialog(
    context,
    title: 'Logout',
    message: 'Sign out of your MarryNest account?',
    confirmLabel: 'Logout',
  );
  if (!confirmed || !context.mounted) return;
  Object? failure;
  try {
    await ref.read(authSessionProvider.notifier).signOut();
  } catch (error) {
    failure = error;
  }
  if (!context.mounted) return;
  ref.read(authFlowProvider.notifier).clear();
  context.go('/home');
  showAppSnackbar(
    context,
    failure == null
        ? 'Signed out.'
        : 'Signed out on this device. Server revocation could not be confirmed.',
  );
}
