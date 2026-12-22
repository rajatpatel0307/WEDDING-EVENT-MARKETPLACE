import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/customer_failure.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../checkout/checkout_ui.dart';

class CartMutationState {
  const CartMutationState({
    this.busy = false,
    this.unknown = false,
    this.error,
  });
  final bool busy, unknown;
  final Object? error;
}

class CartController extends Notifier<CartMutationState> {
  String? _service;
  int? _quantity;
  int _epoch = 0;
  @override
  CartMutationState build() {
    ref.watch(customerIdentityProvider);
    _epoch++;
    _service = null;
    _quantity = null;
    return const CartMutationState();
  }

  Future<bool> set(String id, int? quantity) => _change(id, quantity);

  Future<bool> add(
    String id, {
    required int stock,
    int minimum = 1,
    int maximum = 999,
  }) => _change(
    id,
    null,
    adding: true,
    stock: stock,
    minimum: minimum,
    maximum: maximum,
  );

  Future<bool> _change(
    String id,
    int? quantity, {
    bool adding = false,
    int? stock,
    int minimum = 1,
    int maximum = 999,
  }) async {
    final purchase = ref.read(purchaseFlowProvider);
    if (state.busy ||
        state.unknown ||
        purchase.busy ||
        purchase.unknown ||
        ref.read(customerIdentityProvider) == null) {
      return false;
    }
    final owner = ref.read(customerIdentityProvider);
    final epoch = _epoch;
    _service = id;
    _quantity = quantity;
    state = const CartMutationState(busy: true);
    ref.read(purchaseFlowProvider.notifier).invalidatePreview();
    var writeStarted = false;
    var writeCompleted = false;
    try {
      final repo = ref.read(customerRepositoryProvider);
      if (adding) {
        final cart = await ref.refresh(customerCartProvider.future);
        if (!ref.mounted ||
            epoch != _epoch ||
            owner != ref.read(customerIdentityProvider)) {
          return false;
        }
        final currentPurchase = ref.read(purchaseFlowProvider);
        if (currentPurchase.busy || currentPurchase.unknown) {
          throw const CustomerFailure(
            'Review your pending checkout before changing the cart.',
          );
        }
        final line = cart.lines.where((line) => line.id == id).firstOrNull;
        if (line?.unavailable != null) {
          throw CustomerFailure(line!.unavailable!);
        }
        quantity = (line?.quantity ?? 0) + 1;
        final allowedMinimum = line?.minimum ?? minimum;
        if (quantity < allowedMinimum) quantity = allowedMinimum;
        if (quantity > (line?.maximum ?? maximum) ||
            quantity > (line?.stock ?? stock!)) {
          throw const CustomerFailure(
            'You have reached the available quantity for this item.',
          );
        }
        _quantity = quantity;
        ref.read(purchaseFlowProvider.notifier).invalidatePreview();
      }
      writeStarted = true;
      if (quantity == null) {
        await repo.removeCart(id);
      } else {
        await repo.setCart(id, quantity);
      }
      writeCompleted = true;
      if (!ref.mounted ||
          epoch != _epoch ||
          owner != ref.read(customerIdentityProvider)) {
        return false;
      }
      ref.invalidate(customerCartProvider);
      await ref.read(customerCartProvider.future);
      if (ref.mounted &&
          epoch == _epoch &&
          owner == ref.read(customerIdentityProvider)) {
        state = const CartMutationState();
      }
      return true;
    } catch (error) {
      if (ref.mounted &&
          epoch == _epoch &&
          owner == ref.read(customerIdentityProvider)) {
        state = CartMutationState(
          error: error,
          unknown:
              writeStarted &&
              (writeCompleted || (error is CustomerFailure && error.unknown)),
        );
        ref.invalidate(customerCartProvider);
      }
      return false;
    }
  }

  Future<void> reconcile() async {
    if (state.busy) return;
    final owner = ref.read(customerIdentityProvider);
    final epoch = _epoch;
    state = CartMutationState(busy: true, unknown: state.unknown);
    try {
      final cart = await ref.refresh(customerCartProvider.future);
      if (!ref.mounted ||
          epoch != _epoch ||
          owner != ref.read(customerIdentityProvider)) {
        return;
      }
      final line = cart.lines.where((l) => l.id == _service).firstOrNull;
      final matched = _quantity == null
          ? line == null
          : line?.quantity == _quantity;
      state = CartMutationState(
        unknown: !matched,
        error: matched
            ? null
            : const CustomerFailure(
                'The cart change is not yet verified. Refresh again before changing quantities.',
                unknown: true,
              ),
      );
    } catch (error) {
      if (ref.mounted &&
          epoch == _epoch &&
          owner == ref.read(customerIdentityProvider)) {
        state = CartMutationState(unknown: true, error: error);
      }
    }
  }
}

final cartControllerProvider =
    NotifierProvider<CartController, CartMutationState>(CartController.new);
