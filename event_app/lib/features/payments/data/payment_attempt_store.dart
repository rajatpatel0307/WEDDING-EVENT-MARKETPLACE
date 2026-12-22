import '../domain/payment_attempt.dart';
export '../domain/payment_attempt.dart';

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/payment_models.dart';

class SecurePaymentAttemptStore implements PaymentAttemptStore {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  String _key(String owner, PaymentTarget t) =>
      'mn_payment_${recordId(owner)}_${t.kind}_${recordId(t.id)}';
  @override
  Future<PaymentAttempt?> read(String owner, PaymentTarget target) async {
    final raw = await _storage.read(key: _key(owner, target));
    return raw == null
        ? null
        : PaymentAttempt.fromJson(jsonObject(jsonDecode(raw)));
  }

  @override
  Future<void> save(
    String owner,
    PaymentTarget target,
    PaymentAttempt attempt,
  ) => _storage.write(
    key: _key(owner, target),
    value: jsonEncode(attempt.toJson()),
  );
  @override
  Future<void> clear(String owner, PaymentTarget target) =>
      _storage.delete(key: _key(owner, target));
}
