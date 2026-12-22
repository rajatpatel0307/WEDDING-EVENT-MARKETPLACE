import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../marketplace/marketplace_ui.dart';
import '../../domain/entities/order_entities.dart';

class OrderSummaryCard extends StatelessWidget {
  const OrderSummaryCard({
    super.key,
    required this.order,
    required this.onOpen,
    required this.onTrack,
  });
  final OrderSummary order;
  final VoidCallback onOpen, onTrack;

  @override
  Widget build(BuildContext context) {
    final name = order.name.isNotEmpty
        ? order.name
        : order.items.isNotEmpty
        ? order.items
        : 'Your order';
    final status = order.status == 'OutForDelivery'
        ? 'Out for delivery'
        : order.status;
    final color = order.status == 'Delivered'
        ? AppColors.workspacePrimary
        : order.status == 'Cancelled'
        ? AppColors.error
        : AppColors.primary;
    final stage = const [
      'Pending',
      'Processing',
      'Shipped',
      'OutForDelivery',
      'Delivered',
    ].indexOf(order.status);
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 17;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Order #${order.number}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (order.paymentStatus.isNotEmpty)
                      _PaymentBadge(status: order.paymentStatus),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 76,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: MarketplaceNetworkImage(
                          url: order.image,
                          label: name,
                          aspectRatio: .85,
                          fit: BoxFit.contain,
                          iconOnlyFallback: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: largeText ? null : 2,
                            overflow: largeText ? null : TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                              color: AppColors.heading,
                            ),
                          ),
                          if (order.vendor.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              'Sold by ${order.vendor}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                          if ((order.lineCount ?? 0) > 1) ...[
                            const SizedBox(height: 7),
                            Text(
                              '+ ${order.lineCount! - 1} more ${order.lineCount == 2 ? 'product' : 'products'}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                          if (order.quantity != null) ...[
                            const SizedBox(height: 7),
                            Text(
                              order.lineCount == 1
                                  ? 'Quantity ${order.quantity}'
                                  : '${order.quantity} ${order.quantity == 1 ? 'item' : 'items'} in this order',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: AppColors.muted,
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: AppColors.rule),
                ),
                Row(
                  children: [
                    Icon(
                      order.status == 'Delivered'
                          ? AppIcons.check
                          : order.status == 'Cancelled'
                          ? AppIcons.close
                          : Icons.local_shipping_outlined,
                      size: 17,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (stage >= 0) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    label: 'Order status: $status',
                    child: Row(
                      children: [
                        for (var i = 0; i < 5; i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          Expanded(
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: i <= stage ? color : AppColors.rule,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (order.statusUpdatedAt != null) ...[
                  const SizedBox(height: 9),
                  Text(
                    'Updated ${workspaceDate(order.statusUpdatedAt)}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (largeText || workspaceMoney(order.total).length > 11)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.createdAt == null
                            ? 'Order date unavailable'
                            : 'Placed ${workspaceDate(order.createdAt)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        workspaceMoney(order.total),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.createdAt == null
                              ? 'Order date unavailable'
                              : 'Placed ${workspaceDate(order.createdAt)}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          workspaceMoney(order.total),
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: onOpen,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('View order'),
                    ),
                    if (order.status != 'Cancelled')
                      TextButton(
                        onPressed: onTrack,
                        child: const Text('Track order'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentBadge extends StatelessWidget {
  const _PaymentBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = status == 'Paid'
        ? AppColors.workspacePrimary
        : status == 'Failed'
        ? AppColors.error
        : AppColors.amberInk;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status == 'Paid'
            ? 'Paid'
            : status == 'Pending'
            ? 'Payment pending'
            : status,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
