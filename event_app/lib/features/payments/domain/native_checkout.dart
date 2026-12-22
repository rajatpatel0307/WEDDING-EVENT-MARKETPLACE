import 'payment_models.dart';

abstract class NativeCheckout {
  Future<PaymentProof?> open(CheckoutConfiguration configuration);
  void dispose();
}
