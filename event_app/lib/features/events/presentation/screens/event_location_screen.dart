import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../shared/widgets/location_fields.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../addresses/addresses_ui.dart';

class EventLocationScreen extends ConsumerStatefulWidget {
  const EventLocationScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<EventLocationScreen> createState() =>
      _EventLocationScreenState();
}

class _EventLocationScreenState extends ConsumerState<EventLocationScreen> {
  final _form = GlobalKey<FormState>();
  LocationFormController? _fields;
  String _address = '', _type = 'Other';
  bool _dirty = false;
  final _extra = {
    for (final k in [
      'Location name',
      'Venue name',
      'Contact person',
      'Contact phone',
      'Setup and access instructions',
    ])
      k: TextEditingController(),
  };
  String? _error;
  @override
  void dispose() {
    _fields?.dispose();
    for (final c in _extra.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mutation = ref.watch(
      customerMutationProvider('location:${widget.id}'),
    );
    return WorkspaceScaffold(
      title: 'Event venue and access',
      child: WorkspaceAsync(
        value: ref.watch(eventLocationProvider(widget.id)),
        retry: () => ref.invalidate(eventLocationProvider(widget.id)),
        builder: (location) {
          if (_fields == null) {
            _fields = LocationFormController(location?.address);
            _type = location?.type ?? 'Other';
            _extra['Location name']!.text = location?.name ?? '';
            _extra['Venue name']!.text = location?.venue ?? '';
            _extra['Contact person']!.text = location?.contactName ?? '';
            _extra['Contact phone']!.text = location?.contactPhone ?? '';
            _extra['Setup and access instructions']!.text =
                location?.instructions ?? '';
          }
          return UnsavedWorkspaceForm(
            dirty: _dirty,
            busy: mutation.busy,
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(21),
                children: [
                  const WorkspaceHeading('Event location'),
                  if (_error != null) WorkspaceProblem(message: _error),
                  if (mutation.error != null)
                    WorkspaceProblem(error: mutation.error),
                  AddressSelector(
                    value: _address,
                    onChanged: (id) => setState(() {
                      _address = id;
                      _dirty = true;
                    }),
                    label: 'Copy a saved address',
                    optional: true,
                    enabled: !mutation.busy && !mutation.unknown,
                  ),
                  if (_address.isEmpty)
                    AbsorbPointer(
                      absorbing: mutation.busy || mutation.unknown,
                      child: Column(
                        children: [
                          WorkspaceSelect(
                            label: 'Venue type',
                            value: _type,
                            items: [
                              for (final t in const [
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
                                (t, t),
                            ],
                            onChanged: (t) => setState(() {
                              _type = t;
                              _dirty = true;
                            }),
                          ),
                          for (final e in _extra.entries)
                            WorkspaceField(
                              label: e.key,
                              controller: e.value,
                              maxLength:
                                  e.key == 'Setup and access instructions'
                                  ? 2000
                                  : 200,
                              onChanged: (_) => setState(() => _dirty = true),
                            ),
                          LocationFields(
                            controller: _fields!,
                            error: mutation.error,
                            includeContact: false,
                            onChanged: () => setState(() => _dirty = true),
                          ),
                        ],
                      ),
                    ),
                  PrimaryButton(
                    label: 'Save event location',
                    loading: mutation.busy,
                    onPressed: mutation.unknown
                        ? null
                        : () async {
                            if (!_form.currentState!.validate()) return;
                            EventLocation? value;
                            if (_address.isEmpty) {
                              try {
                                final address = _fields!.value();
                                final error = address.validate();
                                if (error != null) {
                                  setState(() => _error = error);
                                  return;
                                }
                                value = EventLocation(
                                  address: address,
                                  type: _type,
                                  name: _extra['Location name']!.text,
                                  venue: _extra['Venue name']!.text,
                                  contactName: _extra['Contact person']!.text,
                                  contactPhone: _extra['Contact phone']!.text,
                                  instructions:
                                      _extra['Setup and access instructions']!
                                          .text,
                                );
                              } catch (_) {
                                setState(
                                  () => _error = 'Enter valid coordinates, or leave both blank.',
                                );
                                return;
                              }
                            }
                            final result = await ref
                                .read(
                                  customerMutationProvider(
                                    'location:${widget.id}',
                                  ).notifier,
                                )
                                .submit(
                                  (repo) => repo.saveEventLocation(
                                    widget.id,
                                    location: value,
                                    addressId: _address.isEmpty
                                        ? null
                                        : _address,
                                  ),
                                );
                            if (mounted && context.mounted && result != null) {
                              setState(() => _dirty = false);
                              await WidgetsBinding.instance.endOfFrame;
                              if (!context.mounted) return;
                              if (context.canPop()) {
                                context.pop(true);
                              } else {
                                context.go('/events/${widget.id}');
                              }
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
