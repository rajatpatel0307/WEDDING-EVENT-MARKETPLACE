import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../widgets/booking_summary_card.dart';

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});
  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  int _page = 1;
  String _status = '';
  @override
  Widget build(BuildContext context) {
    final query = (page: _page, status: _status);
    final bookings = ref.watch(customerBookingsProvider(query));
    final total = bookings.asData?.value.total;
    return WorkspaceScaffold(
      title: 'My Bookings',
      commerce: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your bookings',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w600,
                          color: AppColors.heading,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Track dates, details and payments.',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                if (total != null)
                  Container(
                    margin: const EdgeInsets.only(left: 12, top: 3),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      '$total',
                      semanticsLabel:
                          '$total ${total == 1 ? 'booking' : 'bookings'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                for (final status in bookingFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: ValueKey(
                        'booking-filter-${status.isEmpty ? 'all' : status}',
                      ),
                      label: Text(status.isEmpty ? 'All bookings' : status),
                      selected: _status == status,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: _status == status
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                      labelStyle: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: _status == status
                            ? AppColors.surface
                            : AppColors.muted,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      onSelected: (_) => setState(() {
                        _status = status;
                        _page = 1;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(customerBookingsProvider(query));
                await settleWorkspaceRefresh(
                  ref.read(customerBookingsProvider(query).future),
                );
              },
              child: ListView(
                key: ValueKey('bookings-$_status-$_page'),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  WorkspaceAsync(
                    value: bookings,
                    retry: () =>
                        ref.invalidate(customerBookingsProvider(query)),
                    builder: (page) => Column(
                      children: [
                        if (page.rows.isEmpty)
                          EmptyState(
                            title: _status.isEmpty
                                ? 'No bookings yet'
                                : 'No ${_status.toLowerCase()} bookings',
                            message: _status.isEmpty
                                ? 'Your booking requests and confirmations will appear here.'
                                : 'Try another status to find your booking.',
                            action: TextButton(
                              onPressed: _status.isEmpty
                                  ? () => context.go('/explore')
                                  : () => setState(() {
                                      _status = '';
                                      _page = 1;
                                    }),
                              child: Text(
                                _status.isEmpty
                                    ? 'Discover services'
                                    : 'Show all bookings',
                              ),
                            ),
                          ),
                        for (final b in page.rows)
                          BookingSummaryCard(
                            key: ValueKey('booking-card-${b.id}'),
                            booking: b,
                            onOpen: () => context.push(
                              '/bookings/${Uri.encodeComponent(b.id)}',
                            ),
                          ),
                        if (page.hasMore || _page > 1)
                          WorkspacePagination(
                            page: _page,
                            hasMore: page.hasMore,
                            onPage: (p) => setState(() => _page = p),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
