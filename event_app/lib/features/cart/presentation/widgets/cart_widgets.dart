import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money_value.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../marketplace/marketplace_ui.dart';
import '../../cart.dart';

class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.line,
    this.onIncrease,
    this.onDecrease,
    this.onRemove,
    this.onOpen,
  });

  final CartLine line;
  final VoidCallback? onIncrease, onDecrease, onRemove, onOpen;

  @override
  Widget build(BuildContext context) {
    final inStock = line.unavailable == null && (line.stock ?? 0) > 0;
    return _CartPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onOpen,
                    child: MarketplaceNetworkImage(
                      key: ValueKey('cart-image-${line.id}'),
                      url: line.image,
                      label: line.name,
                      aspectRatio: .85,
                      iconOnlyFallback: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.heading,
                        height: 1.35,
                      ),
                    ),
                    if (line.vendor.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Sold by ${line.vendor}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      workspaceMoney(line.price),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const Text(
                      'per item',
                      style: TextStyle(fontSize: 10, color: AppColors.muted),
                    ),
                    if (inStock) ...[
                      const SizedBox(height: 9),
                      Text(
                        line.stock! <= 5
                            ? 'Only ${line.stock} left in stock'
                            : 'In stock',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: line.stock! <= 5
                              ? AppColors.amberInk
                              : AppColors.workspacePrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (line.unavailable != null) ...[
            const SizedBox(height: 12),
            WorkspaceProblem(message: line.unavailable),
          ],
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Decrease ${line.name}',
                      onPressed: onDecrease,
                      icon: const Icon(AppIcons.remove, size: 16),
                    ),
                    Text(
                      'Quantity ${line.quantity}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Increase ${line.name}',
                      onPressed: onIncrease,
                      icon: const Icon(AppIcons.add, size: 16),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: onRemove,
                icon: const Icon(AppIcons.trash, size: 15),
                label: const Text('Remove item'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.muted,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.rule),
          ),
          _CartPriceRow('Item total', line.total, emphasize: true),
        ],
      ),
    );
  }
}

class CartOrderSummary extends StatelessWidget {
  const CartOrderSummary({
    super.key,
    required this.cart,
    this.discount,
    this.confirmed = false,
  });
  final ShoppingCart cart;
  final MoneyValue? discount;
  final bool confirmed;

  @override
  Widget build(BuildContext context) => _CartPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Order summary',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.heading,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${cart.count} ${cart.count == 1 ? 'item' : 'items'} in your bag',
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Divider(height: 1, color: AppColors.rule),
        ),
        _CartPriceRow('Items subtotal', cart.subtotal),
        const SizedBox(height: 14),
        _CartPriceRow(
          'Delivery charges',
          cart.shipping,
          free: cart.shipping?.minor == 0,
        ),
        const SizedBox(height: 14),
        _CartPriceRow('Tax', cart.tax),
        if (discount != null && discount!.minor > 0) ...[
          const SizedBox(height: 14),
          _CartPriceRow('Discount', MoneyValue(-discount!.minor)),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Divider(height: 1, color: AppColors.rule),
        ),
        _CartPriceRow('Total amount', cart.total, emphasize: true),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            confirmed
                ? 'Review these prices and delivery charges before placing your order.'
                : 'Prices, taxes and availability are confirmed at checkout.',
            style: const TextStyle(
              fontSize: 11,
              height: 1.5,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    ),
  );
}

class CartCheckoutBar extends StatelessWidget {
  const CartCheckoutBar({
    super.key,
    this.total,
    this.onCheckout,
    this.label = 'Continue to checkout',
    this.loading = false,
  });
  final MoneyValue? total;
  final VoidCallback? onCheckout;
  final String label;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final price = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Total amount',
          style: TextStyle(fontSize: 10, color: AppColors.muted),
        ),
        const SizedBox(height: 3),
        Text(
          workspaceMoney(total),
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    );
    final button = FilledButton(
      onPressed: loading ? null : onCheckout,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          if (loading)
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        if (bounds.maxWidth < 330 ||
            MediaQuery.textScalerOf(context).scale(12) > 16 ||
            workspaceMoney(total).length > 12) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [price, const SizedBox(height: 12), button],
          );
        }
        return Row(
          children: [
            Expanded(child: price),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: button),
          ],
        );
      },
    );
  }
}

class _CartPanel extends StatelessWidget {
  const _CartPanel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x04393335),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class _CartPriceRow extends StatelessWidget {
  const _CartPriceRow(
    this.label,
    this.amount, {
    this.emphasize = false,
    this.free = false,
  });
  final String label;
  final MoneyValue? amount;
  final bool emphasize, free;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            fontSize: emphasize ? 13 : 12,
            fontWeight: emphasize ? FontWeight.w600 : FontWeight.w400,
            color: emphasize ? AppColors.ink : AppColors.muted,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          free ? 'FREE' : workspaceMoney(amount),
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: emphasize ? 16 : 12,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            color: free ? AppColors.workspacePrimary : AppColors.ink,
          ),
        ),
      ),
    ],
  );
}
