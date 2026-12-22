import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../marketplace/marketplace.dart';

class VendorReviewCard extends StatelessWidget {
  const VendorReviewCard({super.key, required this.review});
  final MarketplaceReview review;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.blush,
              child: Icon(AppIcons.user, size: 17, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                review.customer,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.heading,
                ),
              ),
            ),
            if (review.rating != null) ...[
              const Icon(Icons.star, size: 14, color: AppColors.rating),
              const SizedBox(width: 4),
              Text(
                review.rating!.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.heading,
                ),
              ),
            ],
          ],
        ),
        if (review.title?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          Text(
            review.title!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.homeText,
            ),
          ),
        ],
        if (review.text?.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          Text(
            review.text!,
            style: const TextStyle(
              fontSize: 13,
              height: 1.65,
              color: AppColors.homeText,
            ),
          ),
        ],
        if (review.verified) ...[
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(AppIcons.check, size: 13, color: AppColors.positiveText),
              SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Verified review',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.positiveText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
