import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/phase5_providers.dart';
export '../../../app/di/phase5_providers.dart'
    show
        authenticatedRestProvider,
        paymentRepositoryProvider,
        paymentAttemptStoreProvider,
        nativeCheckoutProvider;
import '../../customer_workspace/customer_workspace_ui.dart';

import '../domain/payment_models.dart';

final paymentSummaryProvider = FutureProvider.autoDispose
    .family<PaymentSummary, PaymentTarget>((ref, target) {
      if (ref.watch(customerIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      return ref
          .watch(paymentRepositoryProvider)
          .summary(target, cancel: customerCancellation(ref));
    });
typedef PaymentHistoryQuery = ({
  int page,
  String status,
  String from,
  String to,
  String query,
});
final paymentHistoryProvider = FutureProvider.autoDispose
    .family<PaymentHistory, PaymentHistoryQuery>((ref, q) {
      if (ref.watch(customerIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      return ref
          .watch(paymentRepositoryProvider)
          .history(
            page: q.page,
            status: q.status,
            from: q.from,
            to: q.to,
            query: q.query,
          );
    });
final transactionProvider = FutureProvider.autoDispose
    .family<TransactionDetails, String>((ref, id) {
      if (ref.watch(customerIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      return ref.watch(paymentRepositoryProvider).transaction(id);
    });
final refundsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>((ref, page) {
      if (ref.watch(customerIdentityProvider) == null) {
        throw const CustomerAccessRequired();
      }
      return ref.watch(paymentRepositoryProvider).refunds(page);
    });
