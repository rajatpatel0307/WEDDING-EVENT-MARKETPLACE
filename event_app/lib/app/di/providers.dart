import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cookie_jar/cookie_jar.dart';

import 'package:event_app/app/config/app_config.dart';

import '../../core/network/api_client.dart';
import '../../core/network/graphql_client.dart';
import '../../features/marketplace/marketplace.dart';
import '../../features/marketplace/data/marketplace_api_service.dart';
import '../../features/marketplace/data/marketplace_repository.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/home/data/home_repository.dart';
import '../../core/storage/secure_cookie_storage.dart';
import '../../core/network/native_session_cookies.dart';
import '../../features/auth/auth.dart';
import '../../features/auth/data/auth_repository_impl.dart';
import '../../core/network/customer_api_client.dart';
import '../../features/auth/auth_ui.dart';
import '../../features/customer_workspace/customer_workspace.dart';
import '../../features/customer_workspace/data/repositories/api_customer_repository.dart';

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromDefines());
final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => ApiCustomerRepository(
    CustomerApiClient(
      ref.watch(apiClientProvider),
      webOrigin: ref.watch(appConfigProvider).webOrigin,
      refresh: () => ref.read(authSessionProvider.notifier).refreshSession(),
    ),
  ),
);
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(ref.watch(appConfigProvider));
  final config = ref.watch(appConfigProvider);
  client.dio.interceptors.insert(
    0,
    NativeCookieManager(ref.watch(nativeSessionCookiesProvider), {
      Uri.parse(config.baseUrl).origin,
      Uri.parse(config.graphqlUrl).origin,
    }),
  );
  ref.onDispose(() => client.dio.close(force: true));
  return client;
});

final nativeSessionCookiesProvider = Provider<NativeSessionCookies>((ref) {
  final origin = ref.watch(appConfigProvider).baseUrl;
  return NativeSessionCookies(
    PersistCookieJar(
      ignoreExpires: false,
      persistSession: true,
      storage: SecureCookieStorage(origin),
    ),
  );
});
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (Uri.parse(config.baseUrl).origin != Uri.parse(config.graphqlUrl).origin) {
    throw const FormatException(
      'Mobile cookie sessions require REST and GraphQL on the same API origin.',
    );
  }
  return ApiAuthRepository(
    ref.watch(graphqlClientProvider),
    ref.watch(apiClientProvider),
    ref.watch(nativeSessionCookiesProvider),
  );
});

final graphqlClientProvider = Provider<GraphqlApiClient>(
  (ref) => GraphqlApiClient(
    ref.watch(apiClientProvider),
    ref.watch(appConfigProvider).graphqlUrl,
  ),
);
final marketplaceRepositoryProvider = Provider<MarketplaceRepository>(
  (ref) => ApiMarketplaceRepository(
    MarketplaceApiService(ref.watch(apiClientProvider)),
  ),
);
final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => GraphqlHomeRepository(ref.watch(graphqlClientProvider)),
);
