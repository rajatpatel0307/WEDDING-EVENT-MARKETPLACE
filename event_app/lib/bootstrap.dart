import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/utils/provider_retry.dart';
import 'features/notifications/data/push_service.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializePush();
  runApp(
    const ProviderScope(retry: noAutomaticProviderRetry, child: MarryNestApp()),
  );
}
