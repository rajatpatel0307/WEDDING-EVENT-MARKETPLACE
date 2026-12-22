import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_ui.dart';
import '../features/notifications/presentation/notification_providers.dart';
import '../features/chat/presentation/chat_providers.dart';
import '../features/marketplace/marketplace_ui.dart';

import 'package:event_app/app/routing/app_router.dart';
import 'package:event_app/design_system/theme/app_theme.dart';

class MarryNestApp extends ConsumerStatefulWidget {
  const MarryNestApp({super.key});
  @override
  ConsumerState<MarryNestApp> createState() => _MarryNestAppState();
}

class _MarryNestAppState extends ConsumerState<MarryNestApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(currentLocationProvider.notifier).initialize();
    });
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
    } else if (state == AppLifecycleState.paused) {
      ref.read(socketClientProvider)?.suspend();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(communicationLifecycleProvider);
    return MaterialApp.router(
      title: const String.fromEnvironment(
        'APP_NAME',
        defaultValue: 'MarryNest',
      ),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
