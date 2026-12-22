import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:event_app/app/di/providers.dart';

final bootstrapProvider = FutureProvider<bool>((ref) async {
  ref.watch(appConfigProvider);
  ref.watch(apiClientProvider);
  ref.watch(nativeSessionCookiesProvider);
  // The website has no forced onboarding flow. Public startup stays offline-
  // tolerant; account restoration has its own asynchronous session state.
  return true;
});
