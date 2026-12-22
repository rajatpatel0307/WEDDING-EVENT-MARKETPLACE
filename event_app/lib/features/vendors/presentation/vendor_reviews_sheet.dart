import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../design_system/components/ui_components.dart';
import '../../marketplace/marketplace.dart';
import '../../marketplace/marketplace_ui.dart';
import 'widgets/vendor_review_card.dart';

Future<void> showVendorReviews(
  BuildContext context,
  MarketplaceListing vendor,
) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (_) => VendorReviewsSheet(vendor: vendor),
);

class VendorReviewsSheet extends ConsumerWidget {
  const VendorReviewsSheet({super.key, required this.vendor});
  final MarketplaceListing vendor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(vendorReviewsProvider(vendor.id));
    return DraggableScrollableSheet(
      initialChildSize: .88,
      minChildSize: .5,
      maxChildSize: .96,
      expand: false,
      builder: (context, controller) => SafeArea(
        top: false,
        child: Column(
          key: const ValueKey('vendor-reviews-sheet'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ratings & reviews',
                          style: TextStyle(
                            fontSize: 22,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: AppColors.heading,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          vendor.name,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close reviews',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(AppIcons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: reviews.when(
                loading: () => ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(20),
                  children: const [LoadingSkeleton(count: 3)],
                ),
                error: (error, _) => ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(20),
                  children: [
                    ErrorState(
                      error: error,
                      onRetry: () =>
                          ref.invalidate(vendorReviewsProvider(vendor.id)),
                    ),
                  ],
                ),
                data: (data) => CustomScrollView(
                  controller: controller,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _RatingSummary(data: data),
                            const SizedBox(height: 24),
                            const Text(
                              'Customer reviews',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.heading,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              data.total > VendorReviews.limit
                                  ? 'Latest ${VendorReviews.limit} of ${data.total} reviews'
                                  : 'Newest first',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                            if (data.reviews.isEmpty) ...[
                              const SizedBox(height: 24),
                              EmptyState(
                                title: data.total == 0
                                    ? 'No customer reviews yet'
                                    : 'No written reviews available',
                                message: 'Customer feedback will appear here when available.',
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      sliver: SliverList.builder(
                        itemCount: data.reviews.length > VendorReviews.limit
                            ? VendorReviews.limit
                            : data.reviews.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: VendorReviewCard(review: data.reviews[index]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({required this.data});
  final VendorReviews data;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.total == 0
              ? 'No ratings yet'
              : '${data.average.toStringAsFixed(1)} out of 5',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.heading,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: '${data.average.toStringAsFixed(1)} out of 5 stars',
          child: ExcludeSemantics(
            child: Wrap(
              spacing: 4,
              children: [
                for (var star = 1; star <= 5; star++)
                  Icon(
                    data.average >= star
                        ? Icons.star
                        : data.average >= star - .5
                        ? Icons.star_half
                        : Icons.star_border,
                    size: 20,
                    color: AppColors.rating,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${data.total} ${data.total == 1 ? 'review' : 'reviews'}',
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        for (var star = 5; star >= 1; star--)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              label: '$star stars, ${data.distribution[star] ?? 0} reviews',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Text('$star', style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    const Icon(Icons.star, size: 12, color: AppColors.rating),
                    const SizedBox(width: 10),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: data.total == 0
                            ? 0
                            : ((data.distribution[star] ?? 0) / data.total)
                                  .clamp(0.0, 1.0),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: AppColors.border,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${data.distribution[star] ?? 0}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
