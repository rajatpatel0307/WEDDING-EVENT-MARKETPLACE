import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/components/ui_components.dart';
import 'viewmodels/session_controller.dart';

/// Private business workflows remain outside this authentication phase.
class FeatureAccessScreen extends ConsumerWidget {
  const FeatureAccessScreen({
    super.key,
    required this.feature,
    this.standalone = false,
  });
  final String feature;
  final bool standalone;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: MarryNestAppBar(title: feature),
    body: SafeArea(
      child: SingleChildScrollView(
        child: ref.watch(authSessionProvider).isLoading
            ? const LoadingIndicator(label: 'Loading account…')
            : EmptyState(
                title: feature,
                message: 'This workspace is not yet available in the mobile app. Your existing MarryNest website account and data remain available.',
                action: PrimaryButton(
                  label: 'Explore the marketplace',
                  onPressed: () => context.go('/explore'),
                ),
              ),
      ),
    ),
  );
}
