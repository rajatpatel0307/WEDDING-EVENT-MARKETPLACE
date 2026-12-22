import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

/// Serializes initial secure-store restoration while CookieJar enforces the
/// server's host/path/secure/expiry policy for REST and GraphQL alike.
class NativeSessionCookies {
  NativeSessionCookies(CookieJar backing, {DateTime Function()? now})
    : _backing = backing,
      jar = PolicyCookieJar(backing, now: now);
  final CookieJar _backing;
  final CookieJar jar;
  Future<void>? _ready;
  Future<void> ready() async {
    final future = _ready ??= _backing is PersistCookieJar
        ? _backing.forceInit()
        : Future<void>.value();
    try {
      await future;
    } catch (_) {
      if (identical(_ready, future)) _ready = null;
      rethrow;
    }
  }

  Future<void> clear() async {
    await ready();
    await jar.deleteAll();
  }
}

/// Enforce Secure and an absolute expiry independently of the jar's default
/// scheme/expiry predicate. This also preserves Max-Age deadlines on restart.
class PolicyCookieJar implements CookieJar {
  PolicyCookieJar(this.delegate, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final CookieJar delegate;
  final DateTime Function() _now;
  @override
  bool get ignoreExpires => false;
  @override
  Future<List<Cookie>> loadForRequest(Uri uri) async =>
      (await delegate.loadForRequest(uri))
          .where(
            (cookie) =>
                (!cookie.secure || uri.scheme == 'https') &&
                (cookie.expires == null || cookie.expires!.isAfter(_now())),
          )
          .toList(growable: false);
  @override
  Future<void> saveFromResponse(Uri uri, List<Cookie> cookies) async {
    final accepted = <Cookie>[];
    for (final cookie in cookies) {
      if (cookie.secure && uri.scheme != 'https') continue;
      if (cookie.name.startsWith('__Secure-') && !cookie.secure) continue;
      if (cookie.name.startsWith('__Host-') &&
          (!cookie.secure || cookie.path != '/' || cookie.domain != null)) {
        continue;
      }
      if (cookie.maxAge != null) {
        cookie.expires = _now().add(Duration(seconds: cookie.maxAge!)).toUtc();
      }
      accepted.add(cookie);
    }
    await delegate.saveFromResponse(uri, accepted);
  }

  @override
  Future<void> deleteAll() => delegate.deleteAll();
  @override
  Future<void> delete(Uri uri, [bool withDomainSharedCookie = false]) =>
      delegate.delete(uri, withDomainSharedCookie);
}

class NativeCookieManager extends CookieManager {
  NativeCookieManager(this.sessions, this.allowedOrigins) : super(sessions.jar);
  final NativeSessionCookies sessions;
  final Set<String> allowedOrigins;
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!allowedOrigins.contains(options.uri.origin)) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          error: 'Unconfigured API origin.',
        ),
      );
      return;
    }
    try {
      await sessions.ready();
    } catch (error) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: error,
        ),
      );
      return;
    }
    await super.onRequest(options, handler);
  }
}
