import '../../../core/utils/request_cancellation.dart';
import 'payment_models.dart';

abstract class PaymentRepository {
  Future<PaymentSummary> summary(
    PaymentTarget target, {
    RequestCancellation? cancel,
  });
  Future<CheckoutConfiguration?> create(
    PaymentTarget target,
    String key,
    String mode,
    String? custom,
  );
  Future<bool> verify(PaymentTarget target, PaymentProof proof);
  Future<PaymentSummary> reconcile(PaymentTarget target);
  Future<PaymentHistory> history({
    int page = 1,
    String status = '',
    String from = '',
    String to = '',
    String query = '',
  });
  Future<TransactionDetails> transaction(String id);
  Future<Map<String, dynamic>> refunds(int page);
}
