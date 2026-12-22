import 'package:flutter/foundation.dart';

import 'environment.dart';
import 'feature_flags.dart';
export 'environment.dart';
export 'feature_flags.dart';

class AppConfig {
  AppConfig({
    required this.environment,
    required this.baseUrl,
    this.release = false,
    String? graphqlEndpoint,
    this.displayName = 'MarryNest',
    this.logLevel = AppLogLevel.off,
    this.features = const FeatureFlags(),
    String? webOrigin,
  }) : graphqlUrl = graphqlEndpoint ?? '$baseUrl/graphql',
       webOrigin =
           webOrigin ??
           (environment == AppEnvironment.development
               ? 'http://localhost:5173'
               : 'https://event.myedupulse.com') {
    final browserOrigin = Uri.tryParse(this.webOrigin);
    if (browserOrigin == null ||
        !browserOrigin.hasAuthority ||
        !['https', 'http'].contains(browserOrigin.scheme) ||
        browserOrigin.host.isEmpty ||
        browserOrigin.userInfo.isNotEmpty ||
        browserOrigin.origin != this.webOrigin ||
        ((release || environment != AppEnvironment.development) &&
            browserOrigin.scheme != 'https')) {
      throw const FormatException(
        'WEB_ORIGIN must be the configured website origin (HTTPS outside development).',
      );
    }
    final uri = Uri.tryParse(baseUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.path.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'API_BASE_URL must be an HTTP(S) origin without a path or trailing slash.',
      );
    }
    if ((release || environment != AppEnvironment.development) &&
        uri.scheme != 'https') {
      throw const FormatException(
        'Staging, production and release builds require HTTPS.',
      );
    }
    final graphql = Uri.tryParse(graphqlUrl);
    if (graphql == null ||
        !graphql.hasAuthority ||
        graphql.host.isEmpty ||
        !['http', 'https'].contains(graphql.scheme) ||
        graphql.userInfo.isNotEmpty ||
        graphql.hasFragment ||
        graphql.hasQuery ||
        ((release || environment != AppEnvironment.development) &&
            graphql.scheme != 'https')) {
      throw const FormatException(
        'GRAPHQL_ENDPOINT must be an HTTP(S) URL; staging, production and release require HTTPS.',
      );
    }
  }
  final AppEnvironment environment;
  final String baseUrl;
  final bool release;
  final String graphqlUrl, displayName;
  final String webOrigin;
  final AppLogLevel logLevel;
  final FeatureFlags features;

  factory AppConfig.fromDefines() {
    const env = String.fromEnvironment(
      'APP_ENV',
      defaultValue: kDebugMode ? 'development' : 'production',
    );
    final environment = AppEnvironment.values
        .where((e) => e.name == env)
        .firstOrNull;
    if (environment == null) {
      throw const FormatException(
        'APP_ENV must be development, staging or production.',
      );
    }
    const explicit = String.fromEnvironment('API_BASE_URL');
    const graphql = String.fromEnvironment('GRAPHQL_ENDPOINT');
    const name = String.fromEnvironment('APP_NAME', defaultValue: 'MarryNest');
    const logging = String.fromEnvironment('LOG_LEVEL');
    final logLevel = logging.isEmpty
        ? (environment == AppEnvironment.development && !kReleaseMode
              ? AppLogLevel.info
              : AppLogLevel.off)
        : AppLogLevel.values
              .where((level) => level.name == logging)
              .firstOrNull;
    if (logLevel == null) {
      throw const FormatException('LOG_LEVEL must be off, error or info.');
    }
    if (explicit.isEmpty && environment == AppEnvironment.staging) {
      throw const FormatException(
        'Supply API_BASE_URL when opting into staging.',
      );
    }
    // Android emulators reach the host through 10.0.2.2. USB phones use
    // development.usb.json with adb reverse (see tool/run-usb.ps1).
    final defaultBaseUrl = environment == AppEnvironment.development
        ? (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? 'http://10.0.2.2:8000'
              : 'http://localhost:8000')
        : 'https://eventapi.myedupulse.com';
    return AppConfig(
      environment: environment,
      baseUrl: explicit.isEmpty ? defaultBaseUrl : explicit,
      release: kReleaseMode,
      graphqlEndpoint: graphql.isEmpty ? null : graphql,
      displayName: name,
      logLevel: logLevel,
      features: FeatureFlags.fromDefines(),
      webOrigin: const String.fromEnvironment('WEB_ORIGIN').isEmpty
          ? null
          : const String.fromEnvironment('WEB_ORIGIN'),
    );
  }

  /// Resolve managed media against this device's reachable backend origin.
  String? mediaUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.userInfo.isNotEmpty) return null;
    final resolved =
        uri.path.startsWith('/api/media/') ||
            uri.path.startsWith('/api/review-images/')
        ? Uri.parse(baseUrl)
              .resolve(uri.path + (uri.hasQuery ? '?${uri.query}' : ''))
        : Uri.parse(baseUrl).resolveUri(uri);
    if (!['http', 'https'].contains(resolved.scheme)) return null;
    if ((release || environment != AppEnvironment.development) &&
        resolved.scheme != 'https') {
      return null;
    }
    return resolved.toString();
  }
}
