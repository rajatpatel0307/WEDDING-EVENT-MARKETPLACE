import 'payment_models.dart';

class PaymentAttempt {
  const PaymentAttempt({
    required this.key,
    required this.mode,
    this.custom,
    this.orderId,
  });
  final String key, mode;
  final String? custom, orderId;
  Map<String, Object?> toJson() => {
    'key': key,
    'mode': mode,
    'custom': custom,
    'orderId': orderId,
  };
  factory PaymentAttempt.fromJson(Map<String, dynamic> j) => PaymentAttempt(
    key: j['key'] as String,
    mode: j['mode'] as String,
    custom: j['custom'] as String?,
    orderId: j['orderId'] as String?,
  );
}

abstract class PaymentAttemptStore {
  Future<PaymentAttempt?> read(String owner, PaymentTarget target);
  Future<void> save(String owner, PaymentTarget target, PaymentAttempt attempt);
  Future<void> clear(String owner, PaymentTarget target);
}
