import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../marketplace/marketplace_ui.dart';
import '../../../marketplace/marketplace.dart';
import '../../../addresses/addresses_ui.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../viewmodels/booking_flow.dart';

class BookingFormScreen extends ConsumerStatefulWidget {
  const BookingFormScreen({
    super.key,
    required this.serviceId,
    this.packageId = '',
    this.eventId = '',
  });
  final String serviceId, packageId, eventId;
  @override
  ConsumerState<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends ConsumerState<BookingFormScreen> {
  final _form = GlobalKey<FormState>();
  late BookingFlowKey _key;
  late TextEditingController _quantity, _requirements, _coupon, _date, _start;
  bool _configured = false;
  int _eventPage = 1;
  String? _error;
  @override
  void initState() {
    super.initState();
    _key = (
      serviceId: widget.serviceId,
      packageId: widget.packageId,
      eventId: widget.eventId.isNotEmpty
          ? widget.eventId
          : ref.read(selectedCustomerEventProvider),
    );
    final draft = ref.read(bookingFlowProvider(_key)).draft;
    _quantity = TextEditingController(text: '${draft.quantity}');
    _requirements = TextEditingController(text: draft.requirements);
    _coupon = TextEditingController(text: draft.coupon);
    _date = TextEditingController(text: draft.date);
    _start = TextEditingController(text: draft.start);
  }

  @override
  void dispose() {
    for (final c in [_quantity, _requirements, _coupon, _date, _start]) {
      c.dispose();
    }
    super.dispose();
  }

  void _update(BookingDraft draft) {
    ref.read(bookingFlowProvider(_key).notifier).update(draft);
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookingFlowProvider(_key)),
        flow = ref.read(bookingFlowProvider(_key).notifier);
    final draft = state.draft,
        locked = state.busy || state.unknown || state.result != null;
    return WorkspaceScaffold(
      title: 'Request a Booking',
      commerce: true,
      child: WorkspaceAsync(
        value: ref.watch(serviceDetailsProvider(widget.serviceId)),
        retry: () => ref.invalidate(serviceDetailsProvider(widget.serviceId)),
        builder: (details) {
          final commerce = details.service.offer != null,
              config = details.service.offer?.book;
          if (!_configured) {
            _configured = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || state.result != null || state.unknown) return;
              final quantity = state.draft.quantity < (config?.minimum ?? 1)
                  ? config!.minimum
                  : state.draft.quantity;
              _quantity.text = '$quantity';
              flow.update(
                state.draft.copyWith(commerce: commerce, quantity: quantity),
              );
            });
          }
          if (!details.service.canBook) {
            return const EmptyState(
              title: 'Booking unavailable',
              message: 'This listing is not currently eligible for online booking. Return to the listing for current details.',
            );
          }
          final eventsQuery = (page: _eventPage, status: 'Upcoming');
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(21),
              children: [
                WorkspaceHeading(
                  state.result == null
                      ? 'Thoughtfully booked. Peacefully planned.'
                      : 'Booking request received',
                  description: details.service.name,
                ),
                if (state.result != null)
                  WorkspacePanel(
                    title: state.result!.number ?? 'Booking',
                    child: Column(
                      children: [
                        Text(state.result!.message),
                        const SizedBox(height: 14),
                        const Text(
                          'Review the actual booking and payment status. Vendor acceptance and payment are separate steps.',
                        ),
                        FilledButton(
                          onPressed: () =>
                              context.go('/bookings/${state.result!.id}'),
                          child: const Text('View your booking'),
                        ),
                        TextButton(
                          onPressed: () {
                            flow.startNew();
                            for (final controller in [
                              _requirements,
                              _coupon,
                              _date,
                              _start,
                            ]) {
                              controller.clear();
                            }
                            _quantity.text = '1';
                            setState(() => _configured = false);
                          },
                          child: const Text('Start another booking'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (_error != null) WorkspaceProblem(message: _error),
                  if (state.error != null) WorkspaceProblem(error: state.error),
                  if (state.unknown)
                    WorkspacePanel(
                      title: 'Submission result unknown',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Your request may have completed. Check the server result before submitting anything else.',
                          ),
                          TextButton(
                            onPressed: state.busy
                                ? null
                                : () async {
                                    await flow.reconcile();
                                  },
                            child: const Text('Check booking result'),
                          ),
                          if (state.replayAllowed)
                            OutlinedButton(
                              onPressed: state.busy
                                  ? null
                                  : () => flow.submit(replay: true),
                              child: const Text('Recover the same checkout'),
                            ),
                          if (!commerce)
                            const Text(
                              'Check your booking history before requesting again. Contact support if the outcome remains unclear.',
                            ),
                          TextButton(
                            onPressed: () => context.go('/bookings'),
                            child: const Text('My Bookings'),
                          ),
                        ],
                      ),
                    ),
                  AbsorbPointer(
                    absorbing: locked,
                    child: WorkspacePanel(
                      title: 'Your booking details',
                      child: Column(
                        children: [
                          WorkspaceSelect(
                            label: 'Package',
                            value: draft.packageId,
                            items: [
                              ('', 'Service price'),
                              for (final package in details.packages)
                                (package.id, package.name),
                            ],
                            onChanged: locked
                                ? null
                                : (id) =>
                                      _update(draft.copyWith(packageId: id)),
                          ),
                          if (!commerce) ...[
                            WorkspaceAsync(
                              value: ref.watch(
                                customerEventsProvider(eventsQuery),
                              ),
                              retry: () => ref.invalidate(
                                customerEventsProvider(eventsQuery),
                              ),
                              builder: (events) => Column(
                                children: [
                                  WorkspaceSelect(
                                    label: 'Your event',
                                    value: draft.eventId,
                                    items: [
                                      ('', 'Select an upcoming event'),
                                      if (draft.eventId.isNotEmpty &&
                                          !events.rows.any(
                                            (e) => e.id == draft.eventId,
                                          ))
                                        (
                                          draft.eventId,
                                          'Selected event · validated at review',
                                        ),
                                      for (final event in events.rows.where(
                                        (e) => [
                                          'Planning',
                                          'Confirmed',
                                        ].contains(e.status),
                                      ))
                                        (
                                          event.id,
                                          '${event.name} · ${workspaceDate(event.date)}',
                                        ),
                                    ],
                                    onChanged: locked
                                        ? null
                                        : (id) => _update(
                                            draft.copyWith(eventId: id),
                                          ),
                                  ),
                                  if (events.hasMore || _eventPage > 1)
                                    WorkspacePagination(
                                      page: _eventPage,
                                      hasMore: events.hasMore,
                                      onPage: (p) =>
                                          setState(() => _eventPage = p),
                                    ),
                                ],
                              ),
                            ),
                            Wrap(
                              spacing: 7,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    await context.push('/events/create');
                                    if (mounted) {
                                      ref.invalidate(customerEventsProvider);
                                    }
                                  },
                                  child: const Text('Create an event'),
                                ),
                                if (draft.eventId.isNotEmpty)
                                  TextButton(
                                    onPressed: () => context.push(
                                      '/events/${draft.eventId}/location',
                                    ),
                                    child: const Text('Event venue and access'),
                                  ),
                              ],
                            ),
                            const Text(
                              'Booking date, times, guests and location come from your selected event. The server validates ownership and availability.',
                            ),
                            const SizedBox(height: 14),
                            if (details.locationMode.isNotEmpty)
                              WorkspaceSelect(
                                label: 'Service location',
                                value: draft.locationMode,
                                items: [
                                  ('', 'Use configured service location'),
                                  if (details.locationMode != 'Vendor location')
                                    ('Customer location', 'Customer location'),
                                  if (details.locationMode ==
                                          'Vendor location' ||
                                      details.locationMode == 'Both')
                                    ('Vendor location', 'Vendor location'),
                                ],
                                onChanged: locked
                                    ? null
                                    : (v) => _update(
                                        draft.copyWith(
                                          locationMode: v,
                                          vendorLocationId: '',
                                        ),
                                      ),
                              ),
                            if (details.businessLocations.isNotEmpty &&
                                (draft.locationMode == 'Vendor location' ||
                                    (draft.locationMode.isEmpty &&
                                        details.locationMode ==
                                            'Vendor location')))
                              WorkspaceSelect(
                                label: 'Business location',
                                value: draft.vendorLocationId,
                                items: [
                                  ('', 'Select a business location'),
                                  for (final l in details.businessLocations)
                                    (l.id, '${l.name} · ${l.address}'),
                                ],
                                onChanged: locked
                                    ? null
                                    : (id) => _update(
                                        draft.copyWith(vendorLocationId: id),
                                      ),
                              ),
                          ] else if (config?.mode == 'Scheduled') ...[
                            WorkspaceField(
                              label: 'Booking date',
                              controller: _date,
                              required: true,
                              readOnly: true,
                              onTap: () async {
                                final date = await pickWorkspaceDate(
                                  context,
                                  initial: draft.date,
                                  firstDay: config?.startDate,
                                  lastDay: config?.endDate,
                                );
                                if (date != null && mounted) {
                                  _date.text = date;
                                  _update(
                                    draft.copyWith(date: date, start: ''),
                                  );
                                  _start.clear();
                                }
                              },
                            ),
                            if (config!.slots.isNotEmpty)
                              ReservationSlotSelector(
                                serviceId: widget.serviceId,
                                date: draft.date,
                                quantity: draft.quantity,
                                value: draft.start,
                                slots: config.slots,
                                onChanged: locked
                                    ? null
                                    : (start) =>
                                          _update(draft.copyWith(start: start)),
                              )
                            else
                              WorkspaceField(
                                label: 'Start time (optional)',
                                controller: _start,
                                readOnly: true,
                                onTap: () async {
                                  final start = await pickWorkspaceTime(
                                    context,
                                    initial: draft.start,
                                  );
                                  if (start != null && mounted) {
                                    _start.text = start;
                                    _update(draft.copyWith(start: start));
                                  }
                                },
                              ),
                            Text('Duration: ${config.duration}'),
                            if (config.startDate != null)
                              Text(
                                'Available from ${workspaceDate(config.startDate)}',
                              ),
                            if (config.endDate != null)
                              Text(
                                'Available until ${workspaceDate(config.endDate)}',
                              ),
                          ] else if (commerce)
                            const Text(
                              'This listing uses a quantity reservation with no date or time.',
                            ),
                          if (commerce && _key.eventId.isNotEmpty)
                            const Text(
                              'This listing uses a separate reservation. Its checkout does not support association with an existing event.',
                            ),
                          const SizedBox(height: 14),
                          WorkspaceField(
                            label: 'Quantity',
                            controller: _quantity,
                            errorText: workspaceFieldErrors(
                              state.error,
                            )['quantity'],
                            required: true,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              final n = int.tryParse(v ?? '');
                              return n == null ||
                                      n < (config?.minimum ?? 1) ||
                                      n > (config?.maximum ?? 100000)
                                  ? 'Enter a quantity within the listing limits.'
                                  : null;
                            },
                            onChanged: (v) => _update(
                              draft.copyWith(quantity: int.tryParse(v) ?? 0),
                            ),
                          ),
                          if (config != null)
                            Text(
                              'Allowed quantity: ${config.minimum}–${config.maximum}',
                            ),
                          AddressSelector(
                            value: draft.addressId,
                            onChanged: (id) =>
                                _update(draft.copyWith(addressId: id)),
                            label: commerce
                                ? 'Address (optional)'
                                : 'Billing address (optional)',
                            optional: true,
                            enabled: !locked,
                          ),
                          WorkspaceField(
                            label: 'Special requirements',
                            controller: _requirements,
                            errorText: workspaceFieldErrors(
                              state.error,
                            )[commerce ? 'instructions' : 'requirements'],
                            lines: 3,
                            maxLength: 2000,
                            onChanged: (v) =>
                                _update(draft.copyWith(requirements: v)),
                          ),
                          if (!commerce)
                            WorkspaceField(
                              label: 'Coupon code (optional)',
                              controller: _coupon,
                              maxLength: 50,
                              onChanged: (v) =>
                                  _update(draft.copyWith(coupon: v)),
                            ),
                          if (!commerce)
                            for (final item in details.items.where(
                              (i) => !i.included && int.tryParse(i.id) != null,
                            ))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(item.name)),
                                    const SizedBox(width: 7),
                                    SizedBox(
                                      width: 84,
                                      child: TextFormField(
                                        initialValue:
                                            '${draft.optionalItems[int.parse(item.id)] ?? 0}',
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Units',
                                        ),
                                        onChanged: (v) {
                                          final items = {
                                                ...draft.optionalItems,
                                              },
                                              qty = int.tryParse(v) ?? 0;
                                          if (qty > 0) {
                                            items[int.parse(item.id)] = qty;
                                          } else {
                                            items.remove(int.parse(item.id));
                                          }
                                          _update(
                                            draft.copyWith(
                                              optionalItems: items,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                  if (state.preview != null)
                    BookingReview(preview: state.preview!),
                  if (state.preview == null)
                    PrimaryButton(
                      label: 'Review booking',
                      loading: state.busy,
                      onPressed: state.unknown
                          ? null
                          : () async {
                              if (!_form.currentState!.validate()) return;
                              if (!commerce && draft.eventId.isEmpty) {
                                setState(
                                  () => _error = 'Select an upcoming event.',
                                );
                                return;
                              }
                              if (commerce &&
                                  config?.mode == 'Scheduled' &&
                                  draft.date.isEmpty) {
                                setState(
                                  () => _error = 'Select a booking date.',
                                );
                                return;
                              }
                              await flow.review();
                            },
                    )
                  else ...[
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: state.accepted,
                      title: const Text(
                        'I have reviewed the current booking summary and policies.',
                      ),
                      onChanged: locked ? null : (v) => flow.accept(v ?? false),
                    ),
                    PrimaryButton(
                      label: 'Agree and submit booking',
                      loading: state.busy,
                      onPressed: locked || !state.accepted
                          ? null
                          : () => flow.submit(),
                    ),
                  ],
                  const SizedBox(height: 21),
                  const Text(
                    'Availability is checked again by the server when submitting. A preview does not hold inventory or confirm a booking.',
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class ReservationSlotSelector extends ConsumerWidget {
  const ReservationSlotSelector({
    super.key,
    required this.serviceId,
    required this.date,
    required this.quantity,
    required this.value,
    required this.slots,
    required this.onChanged,
  });
  final String serviceId, date, value;
  final int quantity;
  final List<ReservationSlot> slots;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = {
      if (date.isNotEmpty && quantity > 0)
        for (final slot in slots)
          slot.start: ref.watch(
            reservationSlotProvider((
              serviceId: serviceId,
              date: date,
              start: slot.start,
              quantity: quantity,
            )),
          ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WorkspaceSelect(
          label: 'Time slot',
          value: value,
          items: [
            ('', date.isEmpty ? 'Choose a date first' : 'Select a time slot'),
            for (final slot in slots)
              (
                slot.start,
                '${slot.start} – ${slot.end}${results[slot.start]?.hasError == true
                    ? ' · Unable to check'
                    : results[slot.start]?.isLoading == true
                    ? ' · Checking'
                    : results[slot.start]?.asData?.value.available == false
                    ? ' · Unavailable'
                    : ''}',
              ),
          ],
          disabledValues: {
            for (final slot in slots)
              if (results[slot.start]?.asData?.value.available != true)
                slot.start,
          },
          onChanged: date.isEmpty ? null : onChanged,
        ),
        if (results.values.any((result) => result.hasError))
          TextButton(
            onPressed: () => ref.invalidate(reservationSlotProvider),
            child: const Text('Refresh time slots'),
          ),
      ],
    );
  }
}

class BookingReview extends StatelessWidget {
  const BookingReview({super.key, required this.preview});
  final BookingPreview preview;
  @override
  Widget build(BuildContext context) => WorkspacePanel(
    title: 'Review your booking',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${preview.service} · ${preview.vendor}'),
        if (preview.eventName.isNotEmpty) Text(preview.eventName),
        if (preview.date != null) Text(workspaceDate(preview.date)),
        if (preview.start != null)
          Text(
            'Reservation: ${preview.start} – ${preview.endsAt ?? ''} (India time)',
          ),
        if (preview.remainingCapacity != null)
          Text('${preview.remainingCapacity} available before this request'),
        if (preview.address != null) Text(preview.address!.label),
        for (final item in preview.lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Text(
              '${item.name} × ${item.quantity} · ${workspaceMoney(item.total)}',
            ),
          ),
        MoneyRow('Subtotal', preview.subtotal),
        if (preview.discount != null) MoneyRow('Discount', preview.discount),
        MoneyRow('Tax', preview.tax),
        if (preview.platformFee != null)
          MoneyRow('Platform fee', preview.platformFee),
        MoneyRow('Booking total', preview.total, emphasize: true),
        MoneyRow('Advance required', preview.advance),
        const SizedBox(height: 14),
        Text(
          'Cancellation: ${preview.policy.cancellation.isEmpty ? 'Requires vendor and administrator review.' : preview.policy.cancellation}',
        ),
        Text(
          'Refund: ${preview.policy.refund.isEmpty ? 'Subject to captured payment and policy review.' : preview.policy.refund}',
        ),
        if (preview.policy.terms.isNotEmpty) Text(preview.policy.terms),
      ],
    ),
  );
}
