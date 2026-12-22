import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../marketplace/marketplace_ui.dart';
import '../../../invoices/invoices_ui.dart';

class OrderDetailsScreen extends ConsumerWidget {
  const OrderDetailsScreen({
    super.key,
    required this.id,
    this.tracking = false,
  });
  final String id;
  final bool tracking;
  @override
  Widget build(BuildContext context, WidgetRef ref) => WorkspaceScaffold(
    title: tracking ? 'Order Tracking' : 'Order Details',
    commerce: true,
    child: RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(customerOrderProvider(id));
        await settleWorkspaceRefresh(
          ref.read(customerOrderProvider(id).future),
        );
      },
      child: ListView(
        padding: const EdgeInsets.all(21),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          WorkspaceAsync(
            value: ref.watch(customerOrderProvider(id)),
            retry: () => ref.invalidate(customerOrderProvider(id)),
            builder: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WorkspaceHeading(
                  data.summary.number,
                  description: workspaceDate(data.summary.createdAt),
                ),
                WorkspacePanel(
                  title: 'Order status',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 7,
                        children: [
                          WorkspaceStatus(data.summary.status),
                          WorkspaceStatus(data.summary.paymentStatus),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => context.push('/pay/order/$id'),
                        child: const Text('Payment / server status'),
                      ),
                      if (data.invoiceAvailable)
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DocumentScreen(
                                path: '/api/customer/orders/$id/invoice',
                                title: 'Order invoice',
                              ),
                            ),
                          ),
                          child: const Text('View / share invoice'),
                        ),
                      if (!tracking)
                        TextButton(
                          onPressed: () => context.push('/orders/$id/tracking'),
                          child: const Text('Track order'),
                        ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(customerOrderProvider(id)),
                        child: const Text('Refresh server status'),
                      ),
                    ],
                  ),
                ),
                if (!tracking) ...[
                  WorkspacePanel(
                    title: 'Items',
                    child: Column(
                      children: [
                        for (final item in data.lines)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 21),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (item.image != null)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10.5),
                                    child: MarketplaceNetworkImage(
                                      url: item.image,
                                      label: item.name,
                                    ),
                                  ),
                                const SizedBox(height: 7),
                                Text(item.name),
                                Text(
                                  '${item.vendor} · Quantity ${item.quantity}',
                                ),
                                WorkspaceStatus(item.status),
                                MoneyRow('Unit price', item.price),
                                MoneyRow('Item total', item.total),
                                if (item.serviceId != null)
                                  TextButton(
                                    onPressed: () => context.push(
                                      '/services/${item.serviceId}',
                                    ),
                                    child: const Text('View listing'),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  WorkspacePanel(
                    title: 'Delivery address',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data.address.fullName),
                        Text(data.address.label),
                        Text(data.address.phone),
                      ],
                    ),
                  ),
                  WorkspacePanel(
                    title: 'Order summary',
                    child: Column(
                      children: [
                        MoneyRow('Subtotal', data.subtotal),
                        MoneyRow('Delivery charges', data.shipping),
                        MoneyRow('Tax', data.tax),
                        MoneyRow('Discount', data.discount),
                        MoneyRow('Total', data.summary.total, emphasize: true),
                      ],
                    ),
                  ),
                ],
                WorkspacePanel(
                  title: 'Order tracking',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final line in data.lines)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(line.vendor),
                          subtitle: Text(line.name),
                          trailing: WorkspaceStatus(line.status),
                        ),
                      for (final history in data.history)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(history.status),
                          subtitle: Text(
                            '${workspaceDate(history.date)}\n${history.note}',
                          ),
                        ),
                      if (data.history.isEmpty)
                        const Text('No fulfillment history was returned.'),
                      const SizedBox(height: 14),
                      const Text(
                        'Tracking shows the recorded fulfillment history. No courier reference or delivery estimate is available from this API.',
                      ),
                    ],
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
