import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/customer_failure.dart';
import '../../../../core/utils/transaction_id.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

class PurchaseFlowState {
  const PurchaseFlowState({
    required this.key,
    this.addressId = '',
    this.preview,
    this.accepted = false,
    this.busy = false,
    this.unknown = false,
    this.replayAllowed = false,
    this.error,
    this.result,
  });
  final String key, addressId;
  final PurchasePreview? preview;
  final bool accepted, busy, unknown, replayAllowed;
  final Object? error;
  final MutationResult? result;
}

class PurchaseFlow extends Notifier<PurchaseFlowState> {
  int _generation = 0;
  @override
  PurchaseFlowState build() {
    ref.watch(customerIdentityProvider);
    _generation++;
    return PurchaseFlowState(key: transactionId());
  }

  void selectAddress(String id) {
    if (state.busy || state.unknown) return;
    _generation++;
    state = PurchaseFlowState(key: transactionId(), addressId: id);
  }

  void invalidatePreview() {
    if (!state.busy && !state.unknown) {
      _generation++;
      state = PurchaseFlowState(
        key: transactionId(),
        addressId: state.addressId,
      );
    }
  }

  void accept(bool value) {
    if (state.busy || state.unknown || state.result != null) return;
    state = PurchaseFlowState(
      key: state.key,
      addressId: state.addressId,
      preview: state.preview,
      accepted: value,
    );
  }

  Future<void> review() async {
    if (state.busy ||
        state.unknown ||
        state.result != null ||
        state.addressId.isEmpty ||
        ref.read(customerIdentityProvider) == null) {
      return;
    }
    final old = state,
        generation = ++_generation,
        owner = ref.read(customerIdentityProvider);
    state = PurchaseFlowState(
      key: old.key,
      addressId: old.addressId,
      busy: true,
    );
    try {
      final cart = await ref.refresh(customerCartProvider.future);
      if (!cart.canCheckout) {
        throw const CustomerFailure(
          'Your cart has changed. Review its availability and quantities.',
          status: 409,
        );
      }
      final preview = await ref
          .read(customerRepositoryProvider)
          .purchasePreview(old.addressId, old.key);
      if (preview.total == null ||
          preview.subtotal == null ||
          preview.tax == null ||
          preview.shipping == null ||
          preview.lines.isEmpty) {
        throw const CustomerFailure(
          'Current order pricing is unavailable. Refresh and review again.',
        );
      }
      if (!ref.mounted ||
          generation != _generation ||
          owner != ref.read(customerIdentityProvider)) {
        return;
      }
      state = PurchaseFlowState(
        key: old.key,
        addressId: old.addressId,
        preview: preview,
      );
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = PurchaseFlowState(
          key: old.key,
          addressId: old.addressId,
          error: error,
        );
      }
    }
  }

  Future<MutationResult?> submit({bool replay = false}) async {
    if (state.busy ||
        state.preview == null ||
        !state.accepted ||
        state.result != null ||
        (state.unknown && (!replay || !state.replayAllowed)) ||
        ref.read(customerIdentityProvider) == null) {
      return null;
    }
    final old = state,
        generation = ++_generation,
        owner = ref.read(customerIdentityProvider);
    state = PurchaseFlowState(
      key: old.key,
      addressId: old.addressId,
      preview: old.preview,
      accepted: true,
      busy: true,
      unknown: old.unknown,
    );
    try {
      final result = await ref
          .read(customerRepositoryProvider)
          .placeOrder(old.addressId, old.key, old.preview!);
      if (!ref.mounted ||
          generation != _generation ||
          owner != ref.read(customerIdentityProvider)) {
        return null;
      }
      state = PurchaseFlowState(
        key: old.key,
        addressId: old.addressId,
        result: result,
      );
      invalidateCustomerRecords(ref);
      return result;
    } catch (error) {
      if (!ref.mounted ||
          generation != _generation ||
          owner != ref.read(customerIdentityProvider)) {
        return null;
      }
      final unknown =
          old.unknown || (error is CustomerFailure && error.unknown);
      state = PurchaseFlowState(
        key: old.key,
        addressId: old.addressId,
        preview: unknown ? old.preview : null,
        accepted: unknown,
        unknown: unknown,
        error: error,
      );
      invalidateCustomerRecords(ref);
      return null;
    }
  }

  Future<MutationResult?> reconcile() async {
    if (state.busy ||
        !state.unknown ||
        ref.read(customerIdentityProvider) == null) {
      return null;
    }
    final old = state,
        generation = ++_generation,
        owner = ref.read(customerIdentityProvider);
    state = PurchaseFlowState(
      key: old.key,
      addressId: old.addressId,
      preview: old.preview,
      accepted: true,
      unknown: true,
      busy: true,
    );
    try {
      final result = await ref
          .read(customerRepositoryProvider)
          .checkoutOutcome('order', old.key);
      if (!ref.mounted ||
          generation != _generation ||
          owner != ref.read(customerIdentityProvider)) {
        return null;
      }
      state = PurchaseFlowState(
        key: old.key,
        addressId: old.addressId,
        preview: old.preview,
        accepted: true,
        unknown: result == null,
        replayAllowed: result == null,
        result: result,
      );
      invalidateCustomerRecords(ref);
      return result;
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = PurchaseFlowState(
          key: old.key,
          addressId: old.addressId,
          preview: old.preview,
          accepted: true,
          unknown: true,
          error: error,
        );
      }
      return null;
    }
  }
}

final purchaseFlowProvider = NotifierProvider<PurchaseFlow, PurchaseFlowState>(
  PurchaseFlow.new,
);
