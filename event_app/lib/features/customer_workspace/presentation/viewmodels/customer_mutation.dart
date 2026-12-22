import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/customer_failure.dart';
import '../../customer_workspace.dart';
import '../providers/customer_providers.dart';

class CustomerMutationState {
  const CustomerMutationState({
    this.busy = false,
    this.unknown = false,
    this.error,
    this.result,
  });
  final bool busy, unknown;
  final Object? error;
  final MutationResult? result;
}

/// Shared coordinator for ordinary workspace mutations. An ambiguous create or
/// change cannot be blindly submitted again. Reads remain available for recovery.
class CustomerMutation extends Notifier<CustomerMutationState> {
  CustomerMutation(this.operation);
  final String operation;
  int _epoch = 0;
  @override
  CustomerMutationState build() {
    ref.watch(customerIdentityProvider);
    _epoch++;
    return const CustomerMutationState();
  }

  Future<MutationResult?> submit(
    Future<MutationResult> Function(CustomerRepository) action,
  ) async {
    if (state.busy ||
        state.unknown ||
        ref.read(customerIdentityProvider) == null) {
      return null;
    }
    final owner = ref.read(customerIdentityProvider);
    final epoch = _epoch;
    state = const CustomerMutationState(busy: true);
    try {
      final result = await action(ref.read(customerRepositoryProvider));
      if (!ref.mounted ||
          epoch != _epoch ||
          owner != ref.read(customerIdentityProvider)) {
        return null;
      }
      state = CustomerMutationState(result: result);
      invalidateCustomerRecords(ref);
      return result;
    } catch (e) {
      if (ref.mounted &&
          epoch == _epoch &&
          owner == ref.read(customerIdentityProvider)) {
        state = CustomerMutationState(
          error: e,
          unknown: e is CustomerFailure && e.unknown,
        );
      }
      return null;
    }
  }
}

final customerMutationProvider =
    NotifierProvider.family<CustomerMutation, CustomerMutationState, String>(
      CustomerMutation.new,
    );
