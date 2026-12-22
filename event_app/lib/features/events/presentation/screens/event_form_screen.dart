import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({super.key, this.id});
  final String? id;
  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = {
    for (final key in [
      'Event name',
      'Event date',
      'Event end date (optional)',
      'City',
      'State',
      'Guest count',
      'Budget (INR)',
      'Bride name (if applicable)',
      'Groom name (if applicable)',
      'Start time (optional)',
      'End time (optional)',
      'Your vision',
    ])
      key: TextEditingController(),
  };
  String _type = 'Wedding';
  bool _loaded = false, _dirty = false;
  String? _version, _error;
  String get _operation => 'event:${widget.id ?? 'create'}';
  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(CustomerEvent e) {
    if (_loaded) return;
    _loaded = true;
    _type = e.type;
    _version = e.updatedAt;
    final values = {
      'Event name': e.name,
      'Event date': e.date,
      'Event end date (optional)': e.endDate ?? '',
      'City': e.city,
      'State': e.state,
      'Guest count': '${e.guests}',
      'Budget (INR)': e.budget?.decimal ?? '',
      'Bride name (if applicable)': e.brideName,
      'Groom name (if applicable)': e.groomName,
      'Start time (optional)': e.startTime ?? '',
      'End time (optional)': e.endTime ?? '',
      'Your vision': e.description,
    };
    for (final entry in values.entries) {
      _fields[entry.key]!.text = entry.value;
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    EventInput input;
    try {
      input = EventInput(
        name: _fields['Event name']!.text,
        type: _type,
        date: _fields['Event date']!.text,
        endDate: _fields['Event end date (optional)']!.text,
        city: _fields['City']!.text,
        state: _fields['State']!.text,
        guests: int.tryParse(_fields['Guest count']!.text) ?? 0,
        budget: _fields['Budget (INR)']!.text,
        brideName: _fields['Bride name (if applicable)']!.text,
        groomName: _fields['Groom name (if applicable)']!.text,
        startTime: _fields['Start time (optional)']!.text,
        endTime: _fields['End time (optional)']!.text,
        description: _fields['Your vision']!.text,
        expectedUpdatedAt: _version,
      );
      final validation = input.validate(indiaToday());
      if (validation != null) {
        setState(() => _error = validation);
        return;
      }
    } catch (_) {
      setState(
        () => _error = 'Enter a valid budget with up to two decimal places.',
      );
      return;
    }
    setState(() => _error = null);
    final result = await ref
        .read(customerMutationProvider(_operation).notifier)
        .submit((repo) => repo.saveEvent(input, id: widget.id));
    if (!mounted || result == null) return;
    setState(() => _dirty = false);
    ref
        .read(selectedCustomerEventProvider.notifier)
        .select(result.id ?? widget.id!);
    context.go('/events/${result.id ?? widget.id!}');
  }

  @override
  Widget build(BuildContext context) {
    final mutation = ref.watch(customerMutationProvider(_operation));
    Widget form() => UnsavedWorkspaceForm(
      dirty: _dirty,
      busy: mutation.busy,
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(21),
          children: [
            WorkspaceHeading(
              widget.id == null ? 'A beautiful beginning' : 'Edit your event',
            ),
            if (_error != null) WorkspaceProblem(message: _error),
            if (mutation.error != null) WorkspaceProblem(error: mutation.error),
            if (mutation.unknown)
              const WorkspaceProblem(
                message: 'The save result is unknown. Check My Events before creating or saving another record.',
              ),
            AbsorbPointer(
              absorbing: mutation.busy || mutation.unknown,
              child: Column(
                children: [
                  WorkspaceSelect(
                    label: 'Event type',
                    value: _type,
                    items: [for (final t in eventTypes) (t, t)],
                    onChanged: (v) => setState(() {
                      _type = v;
                      _dirty = true;
                    }),
                  ),
                  for (final entry in _fields.entries)
                    WorkspaceField(
                      label: entry.key,
                      controller: entry.value,
                      errorText:
                          workspaceFieldErrors(mutation.error)[const {
                            'Event name': 'name',
                            'Event date': 'eventDate',
                            'Event end date (optional)': 'endDate',
                            'City': 'city',
                            'State': 'state',
                            'Guest count': 'guests',
                            'Budget (INR)': 'budget',
                            'Bride name (if applicable)': 'brideName',
                            'Groom name (if applicable)': 'groomName',
                            'Start time (optional)': 'startTime',
                            'End time (optional)': 'endTime',
                            'Your vision': 'description',
                          }[entry.key]],
                      required: [
                        'Event name',
                        'Event date',
                        'City',
                        'Guest count',
                        'Budget (INR)',
                      ].contains(entry.key),
                      maxLength: entry.key == 'Your vision'
                          ? 5000
                          : entry.key == 'Event name'
                          ? 200
                          : entry.key.contains('name')
                          ? 150
                          : entry.key.contains('time') ||
                                entry.key.contains('date')
                          ? null
                          : 100,
                      keyboardType:
                          ['Guest count', 'Budget (INR)'].contains(entry.key)
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : null,
                      lines: entry.key == 'Your vision' ? 4 : 1,
                      onChanged: (_) => setState(() => _dirty = true),
                      readOnly:
                          entry.key.contains('date') ||
                          entry.key.contains('time'),
                      onTap: entry.key.contains('date')
                          ? () async {
                              final value = await pickWorkspaceDate(
                                context,
                                initial: entry.value.text,
                              );
                              if (value != null && mounted) {
                                setState(() {
                                  entry.value.text = value;
                                  _dirty = true;
                                });
                              }
                            }
                          : entry.key.contains('time')
                          ? () async {
                              final value = await pickWorkspaceTime(
                                context,
                                initial: entry.value.text,
                              );
                              if (value != null && mounted) {
                                setState(() {
                                  entry.value.text = value;
                                  _dirty = true;
                                });
                              }
                            }
                          : null,
                    ),
                ],
              ),
            ),
            PrimaryButton(
              label: widget.id == null ? 'Create event' : 'Save event',
              loading: mutation.busy,
              onPressed: mutation.unknown ? null : _submit,
            ),
            TextButton(
              onPressed: () => context.push('/events'),
              child: const Text('My Events'),
            ),
          ],
        ),
      ),
    );
    return WorkspaceScaffold(
      title: widget.id == null ? 'Create Event' : 'Edit Event',
      child: widget.id == null
          ? form()
          : WorkspaceAsync(
              value: ref.watch(
                customerEventProvider((id: widget.id!, guestPage: 1)),
              ),
              retry: () => ref.invalidate(
                customerEventProvider((id: widget.id!, guestPage: 1)),
              ),
              builder: (data) {
                _load(data.event);
                return data.event.editable
                    ? form()
                    : const Center(child: Text('This event is read-only.'));
              },
            ),
    );
  }
}
