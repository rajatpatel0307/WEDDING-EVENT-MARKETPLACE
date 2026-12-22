import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});
  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  int _page = 1;
  String _status = '';
  @override
  Widget build(BuildContext context) {
    final query = (page: _page, status: _status);
    return WorkspaceScaffold(
      title: 'My Events',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(customerEventsProvider(query));
          await settleWorkspaceRefresh(
            ref.read(customerEventsProvider(query).future),
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const WorkspaceHeading(
              'Your celebrations',
              description: 'The moments you are bringing to life.',
            ),
            FilledButton.icon(
              onPressed: () => context.push('/events/create'),
              icon: const Icon(AppIcons.calendar, size: 16),
              label: const Text('Create an event'),
            ),
            const SizedBox(height: 21),
            WorkspaceSelect(
              label: 'Show events',
              value: _status,
              items: const [('', 'All events'), ('Upcoming', 'Upcoming')],
              onChanged: (s) => setState(() {
                _status = s;
                _page = 1;
              }),
            ),
            WorkspaceAsync(
              value: ref.watch(customerEventsProvider(query)),
              retry: () => ref.invalidate(customerEventsProvider(query)),
              builder: (data) => Column(
                children: [
                  if (data.rows.isEmpty)
                    const EmptyState(
                      title: 'Your story starts with a date',
                      message: 'Create your first event to start planning.',
                    ),
                  for (final event in data.rows)
                    WorkspacePanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.name,
                            style: AppTypography.display.copyWith(fontSize: 25),
                          ),
                          const SizedBox(height: 7),
                          WorkspaceStatus(event.status),
                          const SizedBox(height: 14),
                          Text('${event.type} · ${workspaceDate(event.date)}'),
                          Text(
                            '${event.city}, ${event.state} · ${event.guests} guests',
                          ),
                          MoneyRow('Budget', event.budget),
                          MoneyRow('Committed', event.committed),
                          TextButton.icon(
                            onPressed: () =>
                                context.push('/events/${event.id}'),
                            icon: const Icon(AppIcons.arrow, size: 16),
                            label: const Text('Manage event'),
                          ),
                        ],
                      ),
                    ),
                  WorkspacePagination(
                    page: _page,
                    hasMore: data.hasMore,
                    onPage: (p) => setState(() => _page = p),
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
