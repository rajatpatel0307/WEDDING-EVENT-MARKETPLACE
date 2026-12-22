import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/bootstrap_provider.dart';

import 'package:event_app/design_system/components/ui_components.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrap = ref.watch(bootstrapProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 350),
                    builder: (context, value, child) =>
                        Opacity(opacity: value, child: child),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 220,
                      semanticLabel: 'MarryNest',
                    ),
                  ),
                  if (bootstrap.hasError)
                    ErrorState(
                      error: bootstrap.error!,
                      onRetry: () {
                        ref.invalidate(bootstrapProvider);
                      },
                    )
                  else
                    const LoadingIndicator(label: 'Preparing your celebration'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
