import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money_value.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../addresses/addresses_ui.dart';
import '../../../cart/cart.dart';
import '../../../cart/presentation/widgets/cart_widgets.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../payments/payments.dart';
import '../../../payments/payments_ui.dart';
import '../viewmodels/purchase_flow.dart';
import '../widgets/checkout_widgets.dart';

class ProductCheckoutScreen extends ConsumerStatefulWidget {
  const ProductCheckoutScreen({super.key});
  @override
  ConsumerState<ProductCheckoutScreen> createState() =>
      _ProductCheckoutScreenState();
}

class _ProductCheckoutScreenState extends ConsumerState<ProductCheckoutScreen> {
  MoneyValue? _submittedTotal;

  Future<void> _placeAndPay() async {
    final flow = ref.read(purchaseFlowProvider.notifier);
    _submittedTotal = ref.read(purchaseFlowProvider).preview?.total;
    final result = await flow.submit();
    if (!mounted || result?.id == null) return;
    await ref
        .read(
          paymentControllerProvider((kind: 'order', id: result!.id!)).notifier,
        )
        .start('balance', null, testOnly: true);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.invalidate(customerCartProvider);
        ref.read(purchaseFlowProvider.notifier).invalidatePreview();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(purchaseFlowProvider),
        flow = ref.read(purchaseFlowProvider.notifier),
        locked = state.busy || state.unknown || state.result != null;
    final cart = ref.watch(customerCartProvider);
    final preview = state.preview;
    final orderId = state.result?.id;
    final PaymentTarget? paymentTarget = orderId == null
        ? null
        : (kind: 'order', id: orderId);
    final payment = paymentTarget == null
        ? const PaymentState()
        : ref.watch(paymentControllerProvider(paymentTarget));
    final paymentSummary = paymentTarget == null
        ? null
        : ref.watch(paymentSummaryProvider(paymentTarget)).asData?.value;
    final paid =
        payment.stage == PaymentStage.confirmed ||
        paymentSummary?.paymentStatus == 'Paid';
    final summary = preview == null
        ? cart.asData?.value
        : ShoppingCart(
            lines: preview.lines,
            subtotal: preview.subtotal,
            shipping: preview.shipping,
            tax: preview.tax,
            total: preview.total,
          );

    Future<void> editCart() async {
      await context.push('/cart');
      if (!mounted) return;
      flow.invalidatePreview();
      ref.invalidate(customerCartProvider);
    }

    Widget orderDetails(ShoppingCart data) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckoutSection(
          title: 'Your items',
          icon: AppIcons.cart,
          action: TextButton(
            onPressed: locked ? null : editCart,
            child: const Text('Edit cart'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (data.lines.isEmpty)
                const EmptyState(
                  title: 'Your cart is empty',
                  message:
                      'Add your celebration essentials before checking out.',
                ),
              for (var i = 0; i < data.lines.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: AppColors.rule),
                  ),
                CheckoutProductTile(
                  line: data.lines[i],
                  fallbackImage: cart.asData?.value.lines
                      .where((line) => line.id == data.lines[i].id)
                      .firstOrNull
                      ?.image,
                ),
              ],
              if (data.lines.isNotEmpty && !data.canCheckout)
                const WorkspaceProblem(
                  message: 'Return to your cart to resolve unavailable items or quantities.',
                ),
            ],
          ),
        ),
        if (data.lines.isNotEmpty)
          CartOrderSummary(
            cart: data,
            discount: preview?.discount,
            confirmed: preview != null,
          ),
      ],
    );

    return WorkspaceScaffold(
      title: 'Checkout',
      commerce: true,
      bottom: state.result != null && paid
          ? FilledButton(
              onPressed: () => context.go('/orders/${state.result!.id}'),
              child: const Text('View your order'),
            )
          : state.result != null
          ? CartCheckoutBar(
              total: paymentSummary?.total ?? _submittedTotal,
              label: payment.busy
                  ? 'Processing payment…'
                  : payment.stage == PaymentStage.unresolved
                  ? 'Check payment status'
                  : 'Pay with Razorpay (Test)',
              loading: payment.busy,
              onCheckout: paymentTarget == null || payment.busy
                  ? null
                  : payment.stage == PaymentStage.unresolved
                  ? () => ref
                        .read(paymentControllerProvider(paymentTarget).notifier)
                        .reconcile()
                  : () => ref
                        .read(paymentControllerProvider(paymentTarget).notifier)
                        .start('balance', null, testOnly: true),
            )
          : CartCheckoutBar(
              total: summary?.total,
              label: preview == null
                  ? 'Review order'
                  : 'Pay with Razorpay (Test)',
              loading: state.busy,
              onCheckout:
                  locked ||
                      state.addressId.isEmpty ||
                      cart.isLoading ||
                      summary?.canCheckout != true
                  ? null
                  : preview == null
                  ? () => flow.review()
                  : !state.accepted
                  ? null
                  : _placeAndPay,
            ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        children: [
          Text(
            state.result == null
                ? 'Review your order'
                : paid
                ? 'Payment successful'
                : 'Complete your payment',
            style: AppTypography.display.copyWith(fontSize: 28),
          ),
          const SizedBox(height: 7),
          const Text(
            'Your celebration essentials, one step closer.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 24),
          CheckoutProgress(
            step: paid
                ? 3
                : state.result != null
                ? 2
                : preview != null
                ? 1
                : 0,
          ),
          if (state.error != null) WorkspaceProblem(error: state.error),
          if (state.result != null)
            CheckoutSection(
              title: state.result!.number ?? 'Order received',
              icon: paid ? AppIcons.check : AppIcons.lock,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: WorkspaceStatus(
                      paid
                          ? 'Paid'
                          : paymentSummary?.paymentStatus ?? 'Pending',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    paid
                        ? 'Your test payment is verified and your order is paid.'
                        : 'Your order is saved. Complete your payment with Razorpay Test Mode.',
                  ),
                  if (paymentSummary?.total != null) ...[
                    const SizedBox(height: 14),
                    MoneyRow(
                      paid ? 'Amount paid' : 'Total to pay',
                      paymentSummary!.total,
                      emphasize: true,
                    ),
                  ],
                  if (payment.busy) ...[
                    const SizedBox(height: 14),
                    const LinearProgressIndicator(),
                  ],
                  if (payment.message.isNotEmpty && !paid) ...[
                    const SizedBox(height: 14),
                    Text(payment.message),
                  ],
                  if (payment.stage == PaymentStage.unresolved &&
                      paymentTarget != null)
                    TextButton(
                      onPressed: () => ref
                          .read(
                            paymentControllerProvider(paymentTarget).notifier,
                          )
                          .start('balance', null, resume: true, testOnly: true),
                      child: const Text('Reopen test checkout'),
                    ),
                  if (!paid)
                    TextButton(
                      onPressed: payment.busy
                          ? null
                          : () => context.go('/orders/$orderId'),
                      child: const Text('View your order'),
                    ),
                ],
              ),
            )
          else ...[
            if (state.unknown)
              CheckoutSection(
                title: 'Order result unknown',
                icon: AppIcons.refresh,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'The request may have completed. Check the existing checkout result before creating another order.',
                    ),
                    TextButton(
                      onPressed: state.busy ? null : () => flow.reconcile(),
                      child: const Text('Check order result'),
                    ),
                    if (state.replayAllowed)
                      OutlinedButton(
                        onPressed: state.busy
                            ? null
                            : () => flow.submit(replay: true),
                        child: const Text('Recover the same checkout'),
                      ),
                    TextButton(
                      onPressed: () => context.push('/orders'),
                      child: const Text('My Orders'),
                    ),
                  ],
                ),
              ),
            CheckoutSection(
              title: 'Delivery details',
              icon: AppIcons.location,
              action: preview == null
                  ? null
                  : TextButton(
                      onPressed: locked ? null : () => flow.selectAddress(''),
                      child: const Text('Change'),
                    ),
              child: preview == null
                  ? AddressSelector(
                      value: state.addressId,
                      onChanged: flow.selectAddress,
                      enabled: !locked,
                      showSelectedDetails: true,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          preview.address.fullName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          preview.address.label,
                          style: const TextStyle(fontSize: 12, height: 1.6),
                        ),
                        if (preview.address.phone.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            preview.address.phone,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            if (preview == null)
              WorkspaceAsync(
                value: cart,
                retry: () => ref.invalidate(customerCartProvider),
                builder: orderDetails,
              )
            else
              orderDetails(summary!),
            if (preview != null)
              CheckoutSection(
                title: 'Ready to place your order?',
                icon: AppIcons.shield,
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(AppIcons.lock, size: 16, color: AppColors.primary),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Razorpay Test Mode',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'No real money will be charged.',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 12),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'I have reviewed the current order and agree to the terms.',
                        style: TextStyle(fontSize: 12, height: 1.5),
                      ),
                      value: state.accepted,
                      onChanged: locked ? null : (v) => flow.accept(v ?? false),
                    ),
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: () => context.push('/terms'),
                          child: const Text('Terms & Conditions'),
                        ),
                        TextButton(
                          onPressed: () => context.push('/privacy'),
                          child: const Text('Privacy Policy'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Text(
                'Your order is created first, then Razorpay opens for your test payment.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.6,
                  color: AppColors.muted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
