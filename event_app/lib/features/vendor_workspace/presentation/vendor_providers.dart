import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/vendor_providers.dart';
export '../../../app/di/vendor_providers.dart';
import '../../../core/utils/request_cancellation.dart';
import '../../../core/errors/customer_failure.dart';
import '../../auth/auth_ui.dart';
import '../../chat/chat_ui.dart' show socketSignalsProvider;
import '../vendor_workspace.dart';

final vendorIdentityProvider = Provider<String?>(
  (ref) => ref.watch(
    authSessionProvider.select((s) {
      final u = s.asData?.value;
      return u?.role == 'Vendor' ? '${u!.id}:${u.vendor?.id}' : null;
    }),
  ),
);
RequestCancellation vendorCancellation(Ref ref) {
  final c = RequestCancellation();
  ref.onDispose(c.cancel);
  return c;
}

VendorRepository requireVendor(Ref ref) {
  if (ref.watch(vendorIdentityProvider) == null) {
    throw const CustomerFailure('A vendor account is required.', status: 403);
  }
  return ref.watch(vendorRepositoryProvider);
}

final vendorAccessProvider = FutureProvider.autoDispose(
  (ref) => requireVendor(ref).access(vendorCancellation(ref)),
);
final vendorVerificationProvider = FutureProvider.autoDispose(
  (ref) => requireVendor(ref).verification(vendorCancellation(ref)),
);
typedef VendorRead = ({String path, String query, VendorArea area});
VendorRead vendorRead(
  String path, {
  Map<String, Object?> query = const {},
  VendorArea area = VendorArea.workspace,
}) => (
  path: path,
  query: Uri(queryParameters: query.map((k, v) => MapEntry(k, '$v'))).query,
  area: area,
);
final vendorDataProvider = FutureProvider.autoDispose
    .family<Object?, VendorRead>((ref, q) {
      final repository = requireVendor(ref);
      ref.listen(socketSignalsProvider, (_, signal) {
        if ([
          'connected',
          'order_updated',
          'new_notification',
        ].contains(signal.asData?.value.event)) {
          ref.invalidateSelf();
        }
      });
      return repository.read(
        q.path,
        query: Uri.splitQueryString(q.query),
        area: q.area,
        cancel: vendorCancellation(ref),
      );
    });
final vendorDashboardProvider = FutureProvider.autoDispose
    .family<VendorDashboard, ({String period, String from, String to})>(
      (ref, q) => requireVendor(ref).dashboard({
        'period': q.period,
        if (q.from.isNotEmpty) 'from': q.from,
        if (q.to.isNotEmpty) 'to': q.to,
      }, vendorCancellation(ref)),
    );
final vendorEarningsProvider = FutureProvider.autoDispose(
  (ref) => requireVendor(ref).earnings(vendorCancellation(ref)),
);

class VendorMutationState {
  const VendorMutationState({
    this.busy = false,
    this.unknown = false,
    this.message = '',
    this.conflict = false,
  });
  final bool busy, unknown, conflict;
  final String message;
}

class VendorMutation extends Notifier<VendorMutationState> {
  int epoch = 0;
  @override
  VendorMutationState build() {
    ref.watch(vendorIdentityProvider);
    epoch++;
    ref.onDispose(() => epoch++);
    return const VendorMutationState();
  }

  Future<Map<String, dynamic>?> run(
    String path,
    String method,
    Map<String, Object?> body, {
    VendorArea area = VendorArea.workspace,
    RequestCancellation? cancel,
    void Function(double)? progress,
  }) async {
    if (state.busy || state.unknown) return null;
    final owner = ref.read(vendorIdentityProvider), generation = epoch;
    if (owner == null) return null;
    state = const VendorMutationState(busy: true);
    try {
      final result = await ref
          .read(vendorRepositoryProvider)
          .write(
            path,
            method,
            body,
            area: area,
            cancel: cancel,
            progress: progress,
          );
      if (!ref.mounted ||
          generation != epoch ||
          ref.read(vendorIdentityProvider) != owner) {
        return null;
      }
      state = VendorMutationState(
        message: vendorText(result['message']).isEmpty
            ? 'Saved.'
            : vendorText(result['message']),
      );
      invalidateVendor(ref);
      return result;
    } catch (e) {
      if (!ref.mounted ||
          generation != epoch ||
          ref.read(vendorIdentityProvider) != owner) {
        return null;
      }
      state = VendorMutationState(
        message: e is CustomerFailure
            ? e.message
            : e is FormatException
            ? e.message
            : 'Unable to save. Refresh your records before trying again.',
        unknown: e is! CustomerFailure || e.unknown,
        conflict: e is CustomerFailure && e.status == 409,
      );
      if (e is CustomerFailure && [401, 403].contains(e.status)) {
        ref.invalidate(vendorAccessProvider);
        await ref.read(authSessionProvider.notifier).refreshSession();
      }
      if (state.conflict) invalidateVendor(ref);
      return null;
    }
  }
}

final vendorMutationProvider =
    NotifierProvider.family<VendorMutation, VendorMutationState, String>(
      (_) => VendorMutation(),
    );
void invalidateVendor(Ref ref) {
  ref.invalidate(vendorDataProvider);
  ref.invalidate(vendorDashboardProvider);
  ref.invalidate(vendorVerificationProvider);
  ref.invalidate(vendorAccessProvider);
  ref.invalidate(vendorEarningsProvider);
}
