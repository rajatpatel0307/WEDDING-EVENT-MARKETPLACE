import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../cart/cart.dart';
import '../../../marketplace/marketplace_ui.dart';

class CheckoutProgress extends StatelessWidget {
  const CheckoutProgress({super.key, required this.step});
  final int step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0)
            const Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 14),
                child: Divider(height: 1, color: AppColors.border),
              ),
            ),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.primary : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: i <= step ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: i < step
                      ? const Icon(
                          AppIcons.check,
                          size: 15,
                          color: Colors.white,
                        )
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: i <= step ? Colors.white : AppColors.muted,
                          ),
                        ),
                ),
                const SizedBox(height: 7),
                Text(
                  const ['Delivery', 'Review', 'Payment'][i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: i == step ? FontWeight.w600 : FontWeight.w400,
                    color: i <= step ? AppColors.primary : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class CheckoutSection extends StatelessWidget {
  const CheckoutSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.action,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.heading,
                  ),
                ),
              ),
              ?action,
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: AppColors.rule),
          ),
          child,
        ],
      ),
    ),
  );
}

class CheckoutProductTile extends StatelessWidget {
  const CheckoutProductTile({
    super.key,
    required this.line,
    this.fallbackImage,
  });
  final CartLine line;
  final String? fallbackImage;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 76,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: MarketplaceNetworkImage(
              key: ValueKey('checkout-image-${line.id}'),
              url: line.image ?? fallbackImage,
              label: line.name,
              aspectRatio: .85,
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
                line.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              if (line.vendor.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  'Sold by ${line.vendor}',
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                workspaceMoney(line.price),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Quantity ${line.quantity}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 10),
              Text(
                'Item total: ${workspaceMoney(line.total)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (line.unavailable != null)
                WorkspaceProblem(message: line.unavailable),
            ],
          ),
        ),
      ],
    ),
  );
}
