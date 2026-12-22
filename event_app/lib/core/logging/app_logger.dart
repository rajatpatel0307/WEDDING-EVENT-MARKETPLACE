import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../app/config/environment.dart';

/// A whitelist logger: URLs, exception messages, bodies, identifiers, headers,
/// cookies and tokens cannot be supplied to the logging API.
class AppLogger {
  AppLogger(this.level, {void Function(String)? sink})
    : _sink = sink ?? debugPrint;
  final AppLogLevel level;
  final void Function(String) _sink;

  void request(String method) {
    if (level != AppLogLevel.info) return;
    _sink(jsonEncode({'event': 'http.request', 'method': _method(method)}));
  }

  void response(int? status) {
    if (level != AppLogLevel.info) return;
    _sink(jsonEncode({'event': 'http.response', 'status': status}));
  }

  void error(String kind, int? status) {
    if (level == AppLogLevel.off) return;
    const allowed = {
      'connectionTimeout',
      'sendTimeout',
      'receiveTimeout',
      'badCertificate',
      'badResponse',
      'cancel',
      'connectionError',
      'unknown',
    };
    _sink(
      jsonEncode({
        'event': 'http.error',
        'kind': allowed.contains(kind) ? kind : 'unknown',
        'status': status,
      }),
    );
  }

  String _method(String value) =>
      const {
        'GET',
        'POST',
        'PUT',
        'PATCH',
        'DELETE',
        'HEAD',
        'OPTIONS',
      }.contains(value)
      ? value
      : 'OTHER';
}
