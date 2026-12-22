import 'dart:convert';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// CookieJar persistence backed by platform secure storage, never plain files.
/// Separate API origins have separate namespaces. Nothing is exposed to UI.
class SecureCookieStorage implements Storage {
  const SecureCookieStorage(this.origin, {FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final String origin;
  final FlutterSecureStorage _storage;
  String _key(String key) =>
      'mn.cookies.v1.${base64Url.encode(utf8.encode(origin))}.${base64Url.encode(utf8.encode(key))}';
  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}
  @override
  Future<String?> read(String key) => _storage.read(key: _key(key));
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: _key(key), value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: _key(key));
  @override
  Future<void> deleteAll(List<String> keys) async {
    for (final key in keys) {
      await delete(key);
    }
  }
}
