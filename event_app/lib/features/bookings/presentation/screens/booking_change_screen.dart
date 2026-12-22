import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../shared/widgets/location_fields.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../marketplace/marketplace_ui.dart';

class BookingChangeScreen extends ConsumerStatefulWidget {
  const BookingChangeScreen({
    super.key,
    required this.id,
    required this.reschedule,
  });
  final String id;
  final bool reschedule;
  @override
  ConsumerState<BookingChangeScreen> createState() =>
      _BookingChangeScreenState();
}

class _BookingChangeScreenState extends ConsumerState<BookingChangeScreen> {
  final _form = GlobalKey<FormState>(),
      _reason = TextEditingController(),
      _date = TextEditingController(),
      _start = TextEditingController(),
      _end = TextEditingController();
  bool _reviewed = false, _checking = false, _dirty = false;
  bool _changeLocation = false;
  String _locationType = 'Other';
  LocationFormController? _location;
  final _venue = {
    for (final label in [
      'Location name',
      'Venue name',
      'Contact person',
      'Contact phone',
      'Setup and access instructions',
    ])
      label: TextEditingController(),
  };
  String? _error;
  @override
  void dispose() {
    for (final c in [_reason, _date, _start, _end]) {
      c.dispose();
    }
    _location?.dispose();
    for (final controller in _venue.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final op = 'change:${widget.id}',
        mutation = ref.watch(customerMutationProvider(op));
    final busy = mutation.busy || _checking;
    return WorkspaceScaffold(
      title: widget.reschedule ? 'Request Reschedule' : 'Request Cancellation',
      commerce: true,
      child: WorkspaceAsync(
        value: ref.watch(customerBookingProvider(widget.id)),
        retry: () => ref.invalidate(customerBookingProvider(widget.id)),
        builder: (booking) => UnsavedWorkspaceForm(
          dirty: _dirty,
          busy: busy,
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(21),
              children: [
                WorkspaceHeading(
                  widget.reschedule
                      ? 'Request a new date'
                      : 'Request cancellation',
                  description: booking.summary.number,
                ),
                if (_error != null) WorkspaceProblem(message: _error),
                if (mutation.error != null)
                  WorkspaceProblem(error: mutation.error),
                WorkspacePanel(
                  title: 'Current booking',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${booking.summary.vendor} · ${workspaceDate(booking.summary.date)}',
                      ),
                      WorkspaceStatus(booking.summary.status),
                      MoneyRow('Booking total', booking.summary.amount),
                      MoneyRow('Paid', booking.summary.paid),
                      MoneyRow('Refund estimate', booking.refundEstimate),
                      Text(booking.refundNote),
                      for (final p in booking.policies) ...[
                        Text('Cancellation: ${p.cancellation}'),
                        Text('Refund: ${p.refund}'),
                      ],
                    ],
                  ),
                ),
                if (!(widget.reschedule
                    ? booking.canReschedule
                    : booking.canCancel))
                  WorkspaceProblem(message: booking.actionReason)
                else ...[
                  AbsorbPointer(
                    absorbing: busy || mutation.unknown,
                    child: Column(
                      children: [
                        if (widget.reschedule) ...[
                          WorkspaceField(
                            label: 'New event date',
                            controller: _date,
                            required: true,
                            readOnly: true,
                            onTap: () async {
                              final date = await pickWorkspaceDate(
                                context,
                                initial: _date.text,
                              );
                              if (date != null && mounted) {
                                setState(() {
                                  _date.text = date;
                                  _reviewed = false;
                                  _dirty = true;
                                });
                              }
                            },
                          ),
                          WorkspaceField(
                            label: 'New start time (optional)',
                            controller: _start,
                            readOnly: true,
                            onTap: () async {
                              final time = await pickWorkspaceTime(
                                context,
                                initial: _start.text,
                              );
                              if (time != null && mounted) {
                                setState(() {
                                  _start.text = time;
                                  _reviewed = false;
                                  _dirty = true;
                                });
                              }
                            },
                          ),
                          WorkspaceField(
                            label: 'New end time (optional)',
                            controller: _end,
                            readOnly: true,
                            onTap: () async {
                              final time = await pickWorkspaceTime(
                                context,
                                initial: _end.text,
                              );
                              if (time != null && mounted) {
                                setState(() {
                                  _end.text = time;
                                  _reviewed = false;
                                  _dirty = true;
                                });
                              }
                            },
                          ),
                        ],
                        WorkspaceField(
                          label: 'Reason',
                          controller: _reason,
                          required: true,
                          maxLength: 1000,
                          lines: 3,
                          validator: (v) => (v ?? '').trim().length < 3
                              ? 'Enter at least 3 characters.'
                              : null,
                          onChanged: (_) => setState(() {
                            _reviewed = false;
                            _dirty = true;
                          }),
                        ),
                        if (widget.reschedule) ...[
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _changeLocation,
                            title: const Text(
                              'Request a different event location',
                            ),
                            onChanged: (value) => setState(() {
                              _changeLocation = value ?? false;
                              _dirty = true;
                              _reviewed = false;
                            }),
                          ),
                          if (_changeLocation) ...[
                            WorkspaceSelect(
                              label: 'Venue type',
                              value: _locationType,
                              items: [
                                for (final type in const [
                                  'Home',
                                  'Marriage Hall',
                                  'Banquet Hall',
                                  'Hotel',
                                  'Farmhouse',
                                  'Outdoor Location',
                                  'Temple',
                                  'Resort',
                                  'Convention Center',
                                  'Other',
                                ])
                                  (type, type),
                              ],
                              onChanged: (value) => setState(() {
                                _locationType = value;
                                _dirty = true;
                                _reviewed = false;
                              }),
                            ),
                            for (final entry in _venue.entries)
                              WorkspaceField(
                                label: entry.key,
                                controller: entry.value,
                                maxLength:
                                    entry.key == 'Setup and access instructions'
                                    ? 2000
                                    : entry.key == 'Contact phone'
                                    ? 25
                                    : 200,
                                lines:
                                    entry.key == 'Setup and access instructions'
                                    ? 3
                                    : 1,
                                validator: entry.key == 'Contact phone'
                                    ? (value) =>
                                          (value ?? '').isEmpty ||
                                              RegExp(r'^[+\d][\d ()-]{6,24}$')
                                                  .hasMatch(value!)
                                          ? null
                                          : 'Enter a valid contact phone.'
                                    : null,
                                onChanged: (_) => setState(() {
                                  _dirty = true;
                                  _reviewed = false;
                                }),
                              ),
                            LocationFields(
                              controller: _location ??= LocationFormController(
                                booking.address,
                              ),
                              includeContact: false,
                              error: mutation.error,
                              onChanged: () => setState(() {
                                _dirty = true;
                                _reviewed = false;
                              }),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  if (_reviewed)
                    WorkspacePanel(
                      title: 'Review your change request',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.reschedule
                                ? 'Requested: ${workspaceDate(_date.text)} ${_start.text} – ${_end.text}'
                                : 'Cancellation requested',
                          ),
                          Text(_reason.text),
                          if (_changeLocation) ...[
                            Text(_venue['Venue name']!.text),
                            Text(_location!.value().label),
                            Text(_venue['Setup and access instructions']!.text),
                          ],
                          const Text(
                            'This is a request for vendor or administrator review. Existing reservations remain in place until the server approves a change. No refund is promised.',
                          ),
                        ],
                      ),
                    ),
                  PrimaryButton(
                    label: _reviewed ? 'Confirm request' : 'Review change',
                    loading: busy,
                    onPressed: mutation.unknown
                        ? null
                        : () async {
                            if (!_form.currentState!.validate()) return;
                            EventLocation? requestedLocation;
                            if (widget.reschedule && _changeLocation) {
                              try {
                                final address = _location!.value();
                                final error = address.validate();
                                if (error != null) {
                                  setState(() => _error = error);
                                  return;
                                }
                                requestedLocation = EventLocation(
                                  address: address,
                                  type: _locationType,
                                  name: _venue['Location name']!.text,
                                  venue: _venue['Venue name']!.text,
                                  contactName: _venue['Contact person']!.text,
                                  contactPhone: _venue['Contact phone']!.text,
                                  instructions:
                                      _venue['Setup and access instructions']!
                                          .text,
                                );
                              } catch (_) {
                                setState(
                                  () => _error = 'Enter both valid coordinates, or leave both blank.',
                                );
                                return;
                              }
                            }
                            if (widget.reschedule &&
                                ((_start.text.isEmpty != _end.text.isEmpty) ||
                                    (_start.text.isNotEmpty &&
                                        _end.text.compareTo(_start.text) <=
                                            0))) {
                              setState(
                                () => _error = 'Provide valid start and end times on the same day.',
                              );
                              return;
                            }
                            if (!_reviewed) {
                              setState(() {
                                _checking = true;
                                _error = null;
                              });
                              try {
                                // Refresh public date availability as advisory information;
                                // requestChange excludes this booking inside its SQL transaction.
                                final service = booking.lines
                                    .map((i) => i.serviceId)
                                    .whereType<String>()
                                    .firstOrNull;
                                if (widget.reschedule && service != null) {
                                  await ref.read(
                                    availabilityProvider((
                                      id: service,
                                      from: _date.text,
                                    )).future,
                                  );
                                }
                                if (mounted) setState(() => _reviewed = true);
                              } catch (_) {
                                if (mounted) {
                                  setState(
                                    () => _error = 'Unable to refresh service availability. Try again before requesting this change.',
                                  );
                                }
                              } finally {
                                if (mounted) setState(() => _checking = false);
                              }
                              return;
                            }
                            final result = await ref
                                .read(customerMutationProvider(op).notifier)
                                .submit(
                                  (repo) => repo.changeBooking(
                                    widget.id,
                                    BookingChangeInput(
                                      kind: widget.reschedule
                                          ? 'Reschedule'
                                          : 'Cancellation',
                                      reason: _reason.text,
                                      date: widget.reschedule
                                          ? _date.text
                                          : null,
                                      start: widget.reschedule
                                          ? _start.text
                                          : null,
                                      end: widget.reschedule ? _end.text : null,
                                      location: requestedLocation,
                                    ),
                                  ),
                                );
                            if (result != null && mounted && context.mounted) {
                              setState(() => _dirty = false);
                              context.go('/bookings/${widget.id}');
                            }
                          },
                  ),
                ],
                TextButton(
                  onPressed: () => context.push('/bookings/${widget.id}'),
                  child: const Text(
                    'Check current booking and change requests',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
