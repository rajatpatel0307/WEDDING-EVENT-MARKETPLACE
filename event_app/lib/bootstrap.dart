import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/utils/provider_retry.dart';
import 'features/notifications/data/push_service.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(retry: noAutomaticProviderRetry, child: MarryNestApp()),
  );
  // Notification setup must not delay the first Flutter frame.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(initializePush());
  });
}
