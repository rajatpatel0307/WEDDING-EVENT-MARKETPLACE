import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_ui.dart';
import '../features/notifications/presentation/notification_providers.dart';
import '../features/chat/presentation/chat_providers.dart';
import '../features/marketplace/marketplace_ui.dart';
import '../features/splash/presentation/launch_experience.dart';

import 'package:event_app/app/routing/app_router.dart';
import 'package:event_app/design_system/theme/app_theme.dart';

class MarryNestApp extends ConsumerStatefulWidget {
  const MarryNestApp({super.key});
  @override
  ConsumerState<MarryNestApp> createState() => _MarryNestAppState();
}

class _MarryNestAppState extends ConsumerState<MarryNestApp>
    with WidgetsBindingObserver {
  bool _locationStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !ref.read(launchExperienceEnabledProvider)) {
        _initializeLocation();
      }
    });
  }

  void _initializeLocation() {
    if (_locationStarted) return;
    _locationStarted = true;
    ref.read(currentLocationProvider.notifier).initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(currentLocationProvider.notifier).resume();
      ref.read(authSessionProvider.notifier).refreshSession();
      ref.read(socketClientProvider)?.resume();
      final owner = ref.read(communicationIdentityProvider);
      if (owner != null) {
        unawaited(
          ref
              .read(pushServiceProvider)
              .start(owner)
              .then((_) {
                if (mounted) ref.invalidate(phoneNotificationStatusProvider);
              })
              .catchError((_) {}),
        );
      }
    } else if (state == AppLifecycleState.paused) {
      ref.read(socketClientProvider)?.suspend();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(communicationLifecycleProvider);
    final launchEnabled = ref.watch(launchExperienceEnabledProvider);
    return MaterialApp.router(
      title: const String.fromEnvironment(
        'APP_NAME',
        defaultValue: 'MarryNest',
      ),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => launchEnabled
          ? LaunchExperience(
              onComplete: _initializeLocation,
              child: child ?? const SizedBox.shrink(),
            )
          : child ?? const SizedBox.shrink(),
    );
  }
}
