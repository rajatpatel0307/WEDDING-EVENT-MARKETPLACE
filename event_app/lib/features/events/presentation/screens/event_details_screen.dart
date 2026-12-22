import '../../../../core/theme/app_theme.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

class EventDetailsScreen extends ConsumerStatefulWidget {
  const EventDetailsScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends ConsumerState<EventDetailsScreen> {
  int _guestPage = 1;
  Future<void> _guest(EventGuest? guest) async {
    final form = GlobalKey<FormState>();
    final fields = {
      for (final entry in {
        'Guest name': guest?.name ?? '',
        'Email': guest?.email ?? '',
        'Phone': guest?.phone ?? '',
        'Group': guest?.group ?? '',
        'Attendees': '${guest?.attendees ?? 1}',
        'Dietary preferences': guest?.dietary ?? '',
        'Notes': guest?.notes ?? '',
      }.entries)
        entry.key: TextEditingController(text: entry.value),
    };
    String status = guest?.status ?? 'Invited',
        invitation = guest?.invitation ?? 'NotSent';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setModal) => Consumer(
          builder: (context, ref, _) {
            final mutation = ref.watch(
              customerMutationProvider(
                'guest:${widget.id}:${guest?.id ?? 'new'}',
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                21,
                21,
                21,
                21 + MediaQuery.viewInsetsOf(sheet).bottom,
              ),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WorkspaceHeading(
                      guest == null ? 'Add guest' : 'Edit guest',
                    ),
                    if (mutation.error != null)
                      WorkspaceProblem(error: mutation.error),
                    for (final entry in fields.entries)
                      WorkspaceField(
                        label: entry.key,
                        controller: entry.value,
                        required: entry.key == 'Guest name',
                        maxLength: entry.key == 'Notes'
                            ? 1000
                            : entry.key == 'Dietary preferences'
                            ? 500
                            : entry.key == 'Group'
                            ? 100
                            : 200,
                        keyboardType: entry.key == 'Attendees'
                            ? TextInputType.number
                            : entry.key == 'Email'
                            ? TextInputType.emailAddress
                            : entry.key == 'Phone'
                            ? TextInputType.phone
                            : null,
                      ),
                    WorkspaceSelect(
                      label: 'RSVP status',
                      value: status,
                      items: [
                        for (final s in const [
                          'Invited',
                          'Accepted',
                          'Declined',
                          'Attended',
                        ])
                          (s, s),
                      ],
                      onChanged: mutation.busy
                          ? null
                          : (s) => setModal(() => status = s),
                    ),
                    WorkspaceSelect(
                      label: 'Invitation status',
                      value: invitation,
                      items: const [('NotSent', 'Not sent'), ('Sent', 'Sent')],
                      onChanged: mutation.busy
                          ? null
                          : (s) => setModal(() => invitation = s),
                    ),
                    PrimaryButton(
                      label: 'Save guest',
                      loading: mutation.busy,
                      onPressed: mutation.unknown
                          ? null
                          : () async {
                              if (!form.currentState!.validate()) return;
                              final result = await ref
                                  .read(
                                    customerMutationProvider(
                                      'guest:${widget.id}:${guest?.id ?? 'new'}',
                                    ).notifier,
                                  )
                                  .submit(
                                    (repo) => repo.saveGuest(
                                      widget.id,
                                      EventGuest(
                                        id: guest?.id ?? '',
                                        name: fields['Guest name']!.text,
                                        status: status,
                                        email: fields['Email']!.text,
                                        phone: fields['Phone']!.text,
                                        group: fields['Group']!.text,
                                        invitation: invitation,
                                        attendees:
                                            int.tryParse(
                                              fields['Attendees']!.text,
                                            ) ??
                                            0,
                                        dietary:
                                            fields['Dietary preferences']!.text,
                                        notes: fields['Notes']!.text,
                                      ),
                                      create: guest == null,
                                    ),
                                  );
                              if (result != null && sheet.mounted) {
                                Navigator.pop(sheet);
                              }
                            },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    // Let the bottom-sheet reverse animation release its editable widgets first.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    for (final c in fields.values) {
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = (id: widget.id, guestPage: _guestPage);
    final archive = ref.watch(customerMutationProvider('archive:${widget.id}'));
    return WorkspaceScaffold(
      title: 'Event Planning',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(eventLocationProvider(widget.id));
          ref.invalidate(customerEventProvider(key));
          await settleWorkspaceRefresh(
            ref.read(customerEventProvider(key).future),
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            WorkspaceAsync(
              value: ref.watch(customerEventProvider(key)),
              retry: () => ref.invalidate(customerEventProvider(key)),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WorkspaceHeading(
                    data.event.name,
                    description:
                        '${data.event.type} · ${workspaceDate(data.event.date)}',
                  ),
                  WorkspacePanel(
                    title: 'Event overview',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WorkspaceStatus(data.event.status),
                        const SizedBox(height: 14),
                        Text('${data.event.city}, ${data.event.state}'),
                        Text('${data.event.guests} guests'),
                        if (data.event.startTime != null)
                          Text(
                            '${data.event.startTime} – ${data.event.endTime ?? ''}',
                          ),
                        if (data.event.endDate != null)
                          Text(
                            'End date: ${workspaceDate(data.event.endDate)}',
                          ),
                        if (data.event.brideName.isNotEmpty)
                          Text('Bride: ${data.event.brideName}'),
                        if (data.event.groomName.isNotEmpty)
                          Text('Groom: ${data.event.groomName}'),
                        if (data.event.description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Text(data.event.description),
                          ),
                        MoneyRow('Budget', data.event.budget),
                        MoneyRow('Committed', data.committed),
                        MoneyRow('Captured payments', data.captured),
                        Wrap(
                          spacing: 7,
                          children: [
                            if (data.event.editable)
                              TextButton(
                                onPressed: () =>
                                    context.push('/events/${widget.id}/edit'),
                                child: const Text('Edit event'),
                              ),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(
                                      selectedCustomerEventProvider.notifier,
                                    )
                                    .select(widget.id);
                                context.go('/explore');
                              },
                              child: const Text('Find services for this event'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  WorkspacePanel(
                    title: 'Event location',
                    child: WorkspaceAsync(
                      value: ref.watch(eventLocationProvider(widget.id)),
                      retry: () =>
                          ref.invalidate(eventLocationProvider(widget.id)),
                      builder: (location) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (location == null)
                            const Text(
                              'Add a venue or copy a saved address before requesting bookings.',
                            )
                          else ...[
                            if (location.venue.isNotEmpty) Text(location.venue),
                            Text(location.address.label),
                            Text(
                              '${location.contactName} ${location.contactPhone}',
                            ),
                            Text(location.instructions),
                          ],
                          if (data.event.editable)
                            Wrap(
                              spacing: 7,
                              children: [
                                TextButton(
                                  onPressed: () => context.push(
                                    '/events/${widget.id}/location',
                                  ),
                                  child: Text(
                                    location == null
                                        ? 'Add event location'
                                        : 'Edit location',
                                  ),
                                ),
                                if (location != null)
                                  TextButton(
                                    onPressed: () async {
                                      final remove =
                                          await showConfirmationDialog(
                                            context,
                                            title: 'Remove location?',
                                            message:
                                                'Remove this event location?',
                                            confirmLabel: 'Remove',
                                          );
                                      if (!remove || !mounted) return;
                                      await ref
                                          .read(
                                            customerMutationProvider(
                                              'location:${widget.id}',
                                            ).notifier,
                                          )
                                          .submit(
                                            (r) => r.saveEventLocation(
                                              widget.id,
                                              remove: true,
                                            ),
                                          );
                                    },
                                    child: const Text('Remove location'),
                                  ),
                              ],
                            ),
                          if (ref
                                  .watch(
                                    customerMutationProvider(
                                      'location:${widget.id}',
                                    ),
                                  )
                                  .error !=
                              null)
                            WorkspaceProblem(
                              error: ref
                                  .watch(
                                    customerMutationProvider(
                                      'location:${widget.id}',
                                    ),
                                  )
                                  .error,
                            ),
                        ],
                      ),
                    ),
                  ),
                  WorkspacePanel(
                    title: 'Associated bookings',
                    child: Column(
                      children: [
                        if (data.bookings.isEmpty)
                          const Text('No services booked for this event yet.'),
                        for (final b in data.bookings)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(b.number),
                            subtitle: Text(
                              '${b.status} · ${workspaceMoney(b.amount)}',
                            ),
                            onTap: () => context.push('/bookings/${b.id}'),
                          ),
                      ],
                    ),
                  ),
                  WorkspacePanel(
                    title: 'Guest list',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${data.guestTotal} guests · ${data.confirmedGuests} confirmed attendees',
                        ),
                        if (data.event.editable)
                          TextButton(
                            onPressed: () => _guest(null),
                            child: const Text('Add guest'),
                          ),
                        for (final guest in data.guests)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(guest.name),
                            subtitle: Text(
                              '${guest.status} · ${guest.attendees} attendee(s) · ${guest.group}',
                            ),
                            onTap: data.event.editable
                                ? () => _guest(guest)
                                : null,
                            trailing: !data.event.editable
                                ? null
                                : IconButton(
                                    tooltip: 'Remove ${guest.name}',
                                    icon: const Icon(AppIcons.trash, size: 18),
                                    onPressed: () async {
                                      final confirmed =
                                          await showConfirmationDialog(
                                            context,
                                            title: 'Remove guest?',
                                            message:
                                                'Remove ${guest.name} from this event?',
                                            confirmLabel: 'Remove',
                                          );
                                      if (!confirmed || !mounted) return;
                                      await ref
                                          .read(
                                            customerMutationProvider(
                                              'guest:${widget.id}:${guest.id}',
                                            ).notifier,
                                          )
                                          .submit(
                                            (r) => r.saveGuest(
                                              widget.id,
                                              guest,
                                              remove: true,
                                            ),
                                          );
                                    },
                                  ),
                          ),
                        WorkspacePagination(
                          page: _guestPage,
                          hasMore: _guestPage * 50 < data.guestTotal,
                          onPage: (p) => setState(() => _guestPage = p),
                        ),
                      ],
                    ),
                  ),
                  if (archive.error != null)
                    WorkspaceProblem(error: archive.error),
                  if (data.event.status != 'Cancelled')
                    OutlinedButton(
                      onPressed: archive.busy || archive.unknown
                          ? null
                          : () async {
                              final confirmed = await showConfirmationDialog(
                                context,
                                title: 'Archive event?',
                                message: 'Archive this event? History is preserved. Active bookings must be resolved first.',
                                confirmLabel: 'Archive',
                              );
                              if (!confirmed || !mounted) return;
                              await ref
                                  .read(
                                    customerMutationProvider(
                                      'archive:${widget.id}',
                                    ).notifier,
                                  )
                                  .submit((r) => r.archiveEvent(widget.id));
                            },
                      child: Text(
                        archive.busy ? 'Archiving…' : 'Archive event',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
