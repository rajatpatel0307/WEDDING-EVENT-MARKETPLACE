import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../widgets/order_summary_card.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});
  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  final _search = TextEditingController();
  int _page = 1;
  String _status = '', _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
    _search.clear();
    _query = '';
    _status = '';
    _page = 1;
  });

  @override
  Widget build(BuildContext context) {
    final query = (page: _page, status: _status, query: _query);
    final orders = ref.watch(searchedCustomerOrdersProvider(query));
    final total = orders.asData?.value.total;
    return WorkspaceScaffold(
      title: 'My Orders',
      commerce: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your orders',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w600,
                          color: AppColors.heading,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Track purchases and delivery updates.',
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
                          '$total ${total == 1 ? 'order' : 'orders'}',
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const ValueKey('order-search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: (value) {
                FocusScope.of(context).unfocus();
                setState(() {
                  _query = value.trim();
                  _page = 1;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by order number',
                prefixIcon: const Icon(AppIcons.search, size: 18),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear order search',
                        onPressed: () => setState(() {
                          _search.clear();
                          _query = '';
                          _page = 1;
                        }),
                        icon: const Icon(AppIcons.close, size: 17),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                for (final status in ['', ...orderStatuses])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: ValueKey(
                        'order-filter-${status.isEmpty ? 'all' : status}',
                      ),
                      label: Text(
                        status.isEmpty
                            ? 'All orders'
                            : status == 'OutForDelivery'
                            ? 'Out for delivery'
                            : status,
                      ),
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
                ref.invalidate(searchedCustomerOrdersProvider(query));
                await settleWorkspaceRefresh(
                  ref.read(searchedCustomerOrdersProvider(query).future),
                );
              },
              child: ListView(
                key: ValueKey('orders-$_status-$_query-$_page'),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  WorkspaceAsync(
                    value: orders,
                    retry: () =>
                        ref.invalidate(searchedCustomerOrdersProvider(query)),
                    builder: (data) => Column(
                      children: [
                        if (data.rows.isEmpty)
                          EmptyState(
                            title: _status.isEmpty && _query.isEmpty
                                ? 'No orders yet'
                                : 'No matching orders',
                            message: _status.isEmpty && _query.isEmpty
                                ? 'Your purchases and delivery updates will appear here.'
                                : 'Try another order number or status.',
                            action: TextButton(
                              onPressed: _status.isEmpty && _query.isEmpty
                                  ? () => context.go('/explore')
                                  : _clearFilters,
                              child: Text(
                                _status.isEmpty && _query.isEmpty
                                    ? 'Explore products'
                                    : 'Clear filters',
                              ),
                            ),
                          ),
                        for (final order in data.rows)
                          OrderSummaryCard(
                            key: ValueKey('order-card-${order.id}'),
                            order: order,
                            onOpen: () => context.push(
                              '/orders/${Uri.encodeComponent(order.id)}',
                            ),
                            onTrack: () => context.push(
                              '/orders/${Uri.encodeComponent(order.id)}/tracking',
                            ),
                          ),
                        if (data.hasMore || _page > 1)
                          WorkspacePagination(
                            page: _page,
                            hasMore: data.hasMore,
                            onPage: (page) => setState(() => _page = page),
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
