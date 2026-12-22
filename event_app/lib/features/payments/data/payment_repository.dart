import '../domain/payment_repository.dart';
export '../domain/payment_repository.dart';
import '../../../core/network/customer_api_client.dart';
import '../../../core/utils/request_cancellation.dart';
import '../domain/payment_models.dart';

class ApiPaymentRepository implements PaymentRepository {
  ApiPaymentRepository(this.client);
  final CustomerApiClient client;
  String _root(PaymentTarget t) {
    recordId(t.id);
    if (!['booking', 'order'].contains(t.kind)) {
      throw const FormatException('Invalid payment target.');
    }
    return '/${t.kind}s/${t.id}';
  }

  @override
  Future<PaymentSummary> summary(
    PaymentTarget target, {
    RequestCancellation? cancel,
  }) async {
    _root(target);
    return PaymentSummary.fromJson(
      jsonObject(
        await client.request(
          '/payment-summary/${target.kind}/${target.id}',
          cancellation: cancel,
        ),
      ),
    );
  }

  @override
  Future<CheckoutConfiguration?> create(
    PaymentTarget target,
    String key,
    String mode,
    String? custom,
  ) async {
    final j = jsonObject(
      await client.request(
        '${_root(target)}/payment-order',
        method: 'POST',
        body: target.kind == 'booking'
            ? {
                'idempotencyKey': key,
                'mode': mode,
                'termsAccepted': true,
                if (mode == 'custom') 'customAmount': custom,
              }
            : {},
      ),
    );
    if (j['alreadyPaid'] == true) return null;
    return CheckoutConfiguration.fromJson(j);
  }

  @override
  Future<bool> verify(PaymentTarget target, PaymentProof proof) async {
    final j = jsonObject(
      await client.request(
        target.kind == 'booking'
            ? '/payments/verify'
            : '/order-payments/verify',
        method: 'POST',
        body: proof.toJson(),
      ),
    );
    return target.kind == 'booking'
        ? j['verified'] == true
        : jsonText(j['id']).toLowerCase() == target.id.toLowerCase();
  }

  @override
  Future<PaymentSummary> reconcile(PaymentTarget target) async {
    await client.request(
      '${_root(target)}/payment-refresh',
      method: 'POST',
      body: {},
    );
    return summary(target);
  }

  @override
  Future<PaymentHistory> history({
    int page = 1,
    String status = '',
    String from = '',
    String to = '',
    String query = '',
  }) async => PaymentHistory.fromJson(
    jsonObject(
      await client.request(
        '/records/payments',
        query: {
          'page': page,
          'pageSize': 20,
          'status': status,
          'from': from,
          'to': to,
          'q': query,
        },
      ),
    ),
  );
  @override
  Future<TransactionDetails> transaction(String id) async =>
      TransactionDetails.fromJson(
        jsonObject(await client.request('/payments/${recordId(id)}')),
      );
  @override
  Future<Map<String, dynamic>> refunds(int page) async => jsonObject(
    await client.request(
      '/refund-requests',
      query: {'page': page, 'pageSize': 20},
    ),
  );
}
