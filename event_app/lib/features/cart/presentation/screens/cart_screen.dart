import '../../../../core/theme/app_theme.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../checkout/checkout_ui.dart';
import '../viewmodels/cart_controller.dart';
import '../widgets/cart_widgets.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mutation = ref.watch(cartControllerProvider),
        cart = ref.watch(customerCartProvider);
    final purchase = ref.watch(purchaseFlowProvider);
    final checkoutPending = purchase.busy || purchase.unknown;
    final blocked = mutation.busy || mutation.unknown || checkoutPending;
    final currentCart = cart.asData?.value;
    return WorkspaceScaffold(
      title: 'My Cart',
      commerce: true,
      bottom: currentCart?.lines.isNotEmpty != true
          ? null
          : CartCheckoutBar(
              total: currentCart!.total,
              onCheckout: blocked || cart.isLoading || !currentCart.canCheckout
                  ? null
                  : () async {
                      await context.push('/checkout');
                      ref.invalidate(customerCartProvider);
                    },
            ),
      child: RefreshIndicator(
        onRefresh: () async {
          if (mutation.unknown) {
            await ref.read(cartControllerProvider.notifier).reconcile();
          } else {
            ref.invalidate(customerCartProvider);
            await settleWorkspaceRefresh(ref.read(customerCartProvider.future));
          }
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your cart',
                          style: AppTypography.display.copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'A little something for your big day.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (currentCart != null)
                    Container(
                      margin: const EdgeInsets.only(left: 12, top: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        '${currentCart.count} ${currentCart.count == 1 ? 'item' : 'items'}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (mutation.error != null) WorkspaceProblem(error: mutation.error),
            if (checkoutPending) ...[
              const WorkspaceProblem(
                message: 'A checkout is still being checked. Review its result before changing your cart.',
              ),
              TextButton(
                onPressed: () => context.push('/checkout'),
                child: const Text('Review checkout result'),
              ),
            ],
            if (mutation.unknown)
              TextButton(
                onPressed: mutation.busy
                    ? null
                    : () =>
                          ref.read(cartControllerProvider.notifier).reconcile(),
                child: const Text('Reconcile cart change'),
              ),
            WorkspaceAsync(
              value: cart,
              retry: () => ref.invalidate(customerCartProvider),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data.lines.isEmpty)
                    EmptyState(
                      title: 'Beautiful finds are waiting',
                      message: 'Discover the finishing touches for your celebration.',
                      action: TextButton(
                        onPressed: () => context.go('/explore'),
                        child: const Text('Explore products'),
                      ),
                    ),
                  for (final line in data.lines)
                    CartItemCard(
                      key: ValueKey('cart-item-${line.id}'),
                      line: line,
                      onOpen: () => context.push(
                        '/services/${Uri.encodeComponent(line.id)}',
                      ),
                      onDecrease:
                          blocked || line.quantity <= (line.minimum ?? 1)
                          ? null
                          : () => ref
                                .read(cartControllerProvider.notifier)
                                .set(line.id, line.quantity - 1),
                      onIncrease:
                          blocked ||
                              line.unavailable != null ||
                              line.quantity >= (line.maximum ?? 999) ||
                              (line.stock != null &&
                                  line.quantity >= line.stock!)
                          ? null
                          : () => ref
                                .read(cartControllerProvider.notifier)
                                .set(line.id, line.quantity + 1),
                      onRemove: blocked
                          ? null
                          : () => ref
                                .read(cartControllerProvider.notifier)
                                .set(line.id, null),
                    ),
                  if (data.checkoutError != null)
                    WorkspaceProblem(message: data.checkoutError),
                  if (data.lines.isNotEmpty) CartOrderSummary(cart: data),
                  if (data.lines.isNotEmpty)
                    Center(
                      child: TextButton.icon(
                        onPressed: () => context.go('/explore'),
                        icon: const Icon(AppIcons.add, size: 16),
                        label: const Text('Continue shopping'),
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
