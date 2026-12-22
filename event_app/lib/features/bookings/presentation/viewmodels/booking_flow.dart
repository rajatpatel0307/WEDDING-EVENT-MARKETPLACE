import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/customer_failure.dart';
import '../../../../core/utils/transaction_id.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

typedef BookingFlowKey = ({String serviceId, String packageId, String eventId});

final reservationSlotProvider = FutureProvider.autoDispose
    .family<
      ReservationAvailability,
      ({String serviceId, String date, String start, int quantity})
    >(
      (ref, q) => requireCustomer(ref).availability(
        q.serviceId,
        date: q.date,
        start: q.start,
        quantity: q.quantity,
        cancel: customerCancellation(ref),
      ),
    );

class BookingFlowState {
  const BookingFlowState({
    required this.draft,
    this.preview,
    this.busy = false,
    this.accepted = false,
    this.unknown = false,
    this.replayAllowed = false,
    this.error,
    this.result,
    this.availability,
  });
  final BookingDraft draft;
  final BookingPreview? preview;
  final ReservationAvailability? availability;
  final bool busy, accepted, unknown, replayAllowed;
  final Object? error;
  final MutationResult? result;
}

class BookingFlow extends Notifier<BookingFlowState> {
  BookingFlow(this.key);
  final BookingFlowKey key;
  int _generation = 0;
  @override
  BookingFlowState build() {
    ref.watch(customerIdentityProvider);
    _generation++;
    return BookingFlowState(
      draft: BookingDraft(
        serviceId: key.serviceId,
        packageId: key.packageId,
        eventId: key.eventId,
        key: transactionId(),
      ),
    );
  }

  void update(BookingDraft draft) {
    if (state.busy || state.unknown || state.result != null) return;
    _generation++;
    state = BookingFlowState(draft: draft);
  }

  void startNew() {
    if (state.busy || state.unknown || state.result == null) return;
    _generation++;
    state = BookingFlowState(
      draft: BookingDraft(
        serviceId: key.serviceId,
        packageId: key.packageId,
        eventId: key.eventId,
        key: transactionId(),
        commerce: state.draft.commerce,
      ),
    );
  }

  void accept(bool value) {
    if (state.busy || state.unknown || state.result != null) return;
    state = BookingFlowState(
      draft: state.draft,
      preview: state.preview,
      availability: state.availability,
      accepted: value,
    );
  }

  Future<void> review() async {
    if (state.busy ||
        state.unknown ||
        state.result != null ||
        ref.read(customerIdentityProvider) == null) {
      return;
    }
    final draft = state.draft,
        generation = ++_generation,
        owner = ref.read(customerIdentityProvider);
    state = BookingFlowState(draft: draft, busy: true);
    try {
      final repo = ref.read(customerRepositoryProvider);
      final available = draft.commerce
          ? await repo.availability(
              draft.serviceId,
              quantity: draft.quantity,
              date: draft.date,
              start: draft.start,
            )
          : null;
      if (available?.available == false) {
        throw const CustomerFailure(
          'That date, time or quantity is no longer available. Choose another option.',
          status: 409,
        );
      }
      final preview = await repo.previewBooking(draft);
      if (preview.total == null ||
          preview.subtotal == null ||
          preview.tax == null ||
          preview.advance == null) {
        throw const CustomerFailure(
          'Current booking pricing is unavailable. Refresh and review again.',
        );
      }
      if (!ref.mounted ||
          generation != _generation ||
          owner != ref.read(customerIdentityProvider)) {
        return;
      }
      state = BookingFlowState(
        draft: draft,
        preview: preview,
        availability: available,
      );
    } catch (error) {
      if (ref.mounted &&
          generation == _generation &&
          owner == ref.read(customerIdentityProvider)) {
        state = BookingFlowState(draft: draft, error: error);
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
    state = BookingFlowState(
      draft: old.draft,
      preview: old.preview,
      accepted: true,
      busy: true,
      unknown: old.unknown,
    );
    try {
      final result = await ref
          .read(customerRepositoryProvider)
          .submitBooking(old.draft, old.preview!);
      if (!ref.mounted ||
          generation != _generation ||
          owner != ref.read(customerIdentityProvider)) {
        return null;
      }
      state = BookingFlowState(draft: old.draft, result: result);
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
      state = BookingFlowState(
        draft: old.draft,
        preview: unknown ? old.preview : null,
        accepted: unknown && old.accepted,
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
    state = BookingFlowState(
      draft: old.draft,
      preview: old.preview,
      accepted: old.accepted,
      unknown: true,
      busy: true,
    );
    try {
      final repo = ref.read(customerRepositoryProvider);
      MutationResult? result;
      if (old.draft.commerce) {
        result = await repo.checkoutOutcome('booking', old.draft.key);
      } else {
        // Legacy /bookings has no idempotency key. Find the existing event /
        // service reservation, then compare details rather than repeating POST.
        for (var page = 1; page <= 100; page++) {
          final records = await repo.bookings(page: page);
          for (final row in records.rows.where(
            (b) => b.eventId == old.draft.eventId,
          )) {
            final details = await repo.booking(row.id, RequestCancellation());
            if (details.lines.any(
              (line) =>
                  line.serviceId == old.draft.serviceId &&
                  (old.draft.packageId.isEmpty
                      ? line.packageId == null
                      : line.packageId == old.draft.packageId),
            )) {
              result = MutationResult(
                id: row.id,
                number: row.number,
                message: 'A matching event booking exists. Review its current details.',
              );
              break;
            }
          }
          if (result != null || !records.hasMore) break;
        }
      }
      if (!ref.mounted ||
          generation != _generation ||
          owner != ref.read(customerIdentityProvider)) {
        return null;
      }
      state = BookingFlowState(
        draft: old.draft,
        preview: old.preview,
        accepted: old.accepted,
        unknown: result == null,
        replayAllowed: result == null && old.draft.commerce,
        result: result,
      );
      invalidateCustomerRecords(ref);
      return result;
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = BookingFlowState(
          draft: old.draft,
          preview: old.preview,
          accepted: old.accepted,
          unknown: true,
          error: error,
        );
      }
      return null;
    }
  }
}

// Retained in memory across navigation. Identity changes reset every instance.
final bookingFlowProvider =
    NotifierProvider.family<BookingFlow, BookingFlowState, BookingFlowKey>(
      BookingFlow.new,
    );
