import '../domain/native_checkout.dart';
export '../domain/native_checkout.dart';

import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../domain/payment_models.dart';

class RazorpayCheckout implements NativeCheckout {
  Razorpay? _sdk;
  Completer<PaymentProof?>? _pending;
  @override
  Future<PaymentProof?> open(CheckoutConfiguration configuration) {
    if (_pending != null) throw StateError('Checkout already active.');
    final pending = _pending = Completer<PaymentProof?>();
    final sdk = _sdk ??= Razorpay();
    sdk.clear();
    sdk.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
      if (pending.isCompleted) return;
      if (response.orderId != configuration.orderId ||
          response.paymentId == null ||
          response.signature == null) {
        pending.completeError(
          const FormatException('Payment identifiers could not be verified.'),
        );
      } else {
        pending.complete(
          PaymentProof(
            response.orderId!,
            response.paymentId!,
            response.signature!,
          ),
        );
      }
    });
    sdk.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
      if (!pending.isCompleted) pending.complete(null);
    });
    sdk.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {
      if (!pending.isCompleted) pending.complete(null);
    });
    try {
      sdk.open(configuration.toSdkOptions());
    } catch (e) {
      if (!pending.isCompleted) pending.completeError(e);
    }
    return pending.future.whenComplete(() {
      _pending = null;
      sdk.clear();
    });
  }

  @override
  void dispose() {
    _sdk?.clear();
    final pending = _pending;
    if (pending != null && !pending.isCompleted) pending.complete(null);
  }
}
