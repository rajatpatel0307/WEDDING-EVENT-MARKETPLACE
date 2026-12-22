import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/transaction_id.dart';
import '../../../core/errors/customer_failure.dart';
import '../../../shared/widgets/workspace_widgets.dart' show workspaceError;
import '../../customer_workspace/customer_workspace_ui.dart';
import '../domain/payment_models.dart';
import '../domain/payment_attempt.dart';
import 'payment_providers.dart';

class PaymentController extends Notifier<PaymentState> {
  PaymentController(this.target);
  final PaymentTarget target;
  int _epoch = 0;
  @override
  PaymentState build() {
    ref.watch(customerIdentityProvider);
    _epoch++;
    return const PaymentState();
  }

  bool _current(int epoch, String owner) =>
      ref.mounted &&
      _epoch == epoch &&
      ref.read(customerIdentityProvider) == owner;
  void nextPayment() {
    if (!state.locked) state = const PaymentState();
  }

  void _refresh() {
    ref.invalidate(paymentSummaryProvider(target));
    ref.invalidate(paymentHistoryProvider);
    invalidateCustomerRecords(ref);
  }

  Future<void> start(
    String mode,
    String? custom, {
    bool resume = false,
    bool testOnly = false,
  }) async {
    final owner = ref.read(customerIdentityProvider);
    if (owner == null || state.busy || (state.locked && !resume)) return;
    final epoch = ++_epoch,
        store = ref.read(paymentAttemptStoreProvider),
        repository = ref.read(paymentRepositoryProvider),
        checkout = ref.read(nativeCheckoutProvider);
    state = const PaymentState(
      stage: PaymentStage.creating,
      message: 'Preparing secure checkout…',
    );
    bool attempted = false;
    try {
      final old = await store.read(owner, target);
      if (!_current(epoch, owner)) return;
      if (old != null && !resume) {
        state = const PaymentState(
          stage: PaymentStage.unresolved,
          message: 'Your previous payment needs verification. Check server status before continuing.',
        );
        return;
      }
      // A reference is required to resume an interrupted checkout. An ambiguous
      // create response is kept blocked until support reconciles the provider.
      if (resume && old?.orderId == null) {
        throw const FormatException(
          'Checkout outcome requires support review.',
        );
      }
      final summary = await repository.summary(target);
      if (!_current(epoch, owner)) return;
      if (old != null && summary.captured(old.orderId)) {
        await store.clear(owner, target);
        if (_current(epoch, owner)) {
          state = const PaymentState(
            stage: PaymentStage.confirmed,
            message: 'Payment verified by the server.',
          );
        }
        _refresh();
        return;
      }
      final attempt =
          old ??
          PaymentAttempt(key: transactionId(), mode: mode, custom: custom);
      await store.save(owner, target, attempt);
      if (!_current(epoch, owner)) return;
      attempted = true;
      final configuration = await repository.create(
        target,
        attempt.key,
        attempt.mode,
        attempt.custom,
      );
      if (!_current(epoch, owner)) return;
      if (configuration == null) {
        await _reconcile(epoch, owner);
        return;
      }
      if (testOnly && !configuration.isTestMode) {
        throw const CustomerFailure(
          'This checkout requires Razorpay Test Mode. Please check the payment configuration.',
          status: 400,
        );
      }
      if (resume && configuration.orderId != old!.orderId) {
        throw const FormatException('Checkout reference changed.');
      }
      await store.save(
        owner,
        target,
        PaymentAttempt(
          key: attempt.key,
          mode: attempt.mode,
          custom: attempt.custom,
          orderId: configuration.orderId,
        ),
      );
      if (!_current(epoch, owner)) return;
      state = const PaymentState(
        stage: PaymentStage.checkout,
        message: 'Secure checkout opened',
      );
      final proof = await checkout.open(configuration);
      if (!_current(epoch, owner)) return;
      state = const PaymentState(
        stage: PaymentStage.verifying,
        message: 'Verifying payment with the server…',
      );
      if (proof != null) {
        if (proof.orderId != configuration.orderId) {
          throw const FormatException('Payment reference mismatch.');
        }
        await repository.verify(target, proof);
      }
      if (!_current(epoch, owner)) return;
      await _reconcile(epoch, owner);
    } catch (error) {
      if (_current(epoch, owner)) {
        if (!resume &&
            attempted &&
            state.stage == PaymentStage.creating &&
            error is CustomerFailure &&
            [400, 401, 403, 404, 422].contains(error.status)) {
          await store.clear(owner, target);
          if (!_current(epoch, owner)) return;
          attempted = false;
        }
        state = PaymentState(
          stage: attempted || resume
              ? PaymentStage.unresolved
              : PaymentStage.error,
          message: attempted || resume
              ? 'Your payment status is being verified. Check server status before attempting another payment. ${workspaceError(error)}'
              : workspaceError(error),
        );
        _refresh();
      }
    }
  }

  Future<void> restore() async {
    final owner = ref.read(customerIdentityProvider);
    if (owner == null || state.busy) return;
    final epoch = _epoch;
    try {
      final attempt = await ref
          .read(paymentAttemptStoreProvider)
          .read(owner, target);
      if (_current(epoch, owner) && attempt != null) await reconcile();
    } catch (_) {
      if (_current(epoch, owner)) {
        state = const PaymentState(
          stage: PaymentStage.unresolved,
          message: 'Payment recovery is unavailable. Contact support before paying again.',
        );
      }
    }
  }

  Future<void> reconcile() async {
    final owner = ref.read(customerIdentityProvider);
    if (owner == null) return;
    if (state.busy) return;
    final epoch = ++_epoch;
    state = const PaymentState(
      stage: PaymentStage.verifying,
      message: 'Checking server status…',
    );
    try {
      await _reconcile(epoch, owner);
    } catch (error) {
      if (_current(epoch, owner)) {
        state = PaymentState(
          stage: PaymentStage.unresolved,
          message: workspaceError(error),
        );
      }
    }
  }

  Future<void> _reconcile(int epoch, String owner) async {
    final store = ref.read(paymentAttemptStoreProvider),
        repository = ref.read(paymentRepositoryProvider);
    final attempt = await store.read(owner, target);
    final summary = await repository.reconcile(target);
    if (!_current(epoch, owner)) return;
    if (summary.captured(attempt?.orderId) ||
        (target.kind == 'order' && summary.paymentStatus == 'Paid')) {
      await store.clear(owner, target);
      if (_current(epoch, owner)) {
        state = const PaymentState(
          stage: PaymentStage.confirmed,
          message: 'Payment verified by the server.',
        );
      }
    } else {
      state = PaymentState(
        stage: attempt == null ? PaymentStage.idle : PaymentStage.unresolved,
        message: attempt == null ? 'Server status refreshed.' : 'Payment is not confirmed. You can check again or reopen the same checkout. If the checkout reference is unavailable, contact support.',
      );
    }
    if (_current(epoch, owner)) _refresh();
  }
}

final paymentControllerProvider =
    NotifierProvider.family<PaymentController, PaymentState, PaymentTarget>(
      PaymentController.new,
    );
