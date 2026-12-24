import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../wishlist/wishlist_ui.dart';
import '../../marketplace.dart';
import 'marketplace_cards.dart';

/// Discovery cards have their own layout so home and saved listings stay stable.
class ExploreListingCard extends StatelessWidget {
  const ExploreListingCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.horizontal = false,
  });
  final MarketplaceListing listing;
  final VoidCallback onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
    final sideBySide = horizontal && !largeText;
    final photo = Stack(
      children: [
        MarketplaceNetworkImage(
          url: listing.image,
          label: listing.name,
          aspectRatio: sideBySide ? .82 : 1.28,
          iconOnlyFallback: true,
        ),
        if (!listing.isPackage)
          Positioned(
            top: 6,
            right: 6,
            child: MarketplaceWishlistButton(
              id: listing.id,
              type: listing.isVendor ? 'Vendor' : 'Service',
            ),
          ),
        if (listing.featured)
          Positioned(
            left: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Featured',
                style: TextStyle(
                  fontSize: 9,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
    final information = Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (listing.category ??
                    (listing.isVendor ? 'Wedding professional' : listing.type))
                .toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 8.5,
              height: 1.5,
              letterSpacing: .7,
              color: AppColors.eyebrow,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            listing.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: AppColors.heading,
            ),
          ),
          if (listing.city?.isNotEmpty ?? false) ...[
            const SizedBox(height: 7),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(AppIcons.location, size: 12, color: AppColors.muted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    listing.city!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (listing.hasReviewSummary) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 4,
              runSpacing: 3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: AppColors.rating,
                ),
                if (listing.reviews > 0 && listing.rating != null) ...[
                  Text(
                    listing.rating!.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                    ),
                  ),
                  Text(
                    '(${listing.reviews} ${listing.reviews == 1 ? 'review' : 'reviews'})',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
                ] else
                  const Text(
                    'No reviews yet',
                    style: TextStyle(fontSize: 10, color: AppColors.muted),
                  ),
              ],
            ),
          ],
          if (listing.verified || listing.capacity != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 5,
              children: [
                if (listing.verified)
                  const Text(
                    'Verified',
                    style: TextStyle(fontSize: 10, color: AppColors.primary),
                  ),
                if (listing.capacity != null)
                  Text(
                    'Up to ${listing.capacity} guests',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ],
          const Spacer(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.rule),
          ),
          if (listing.offerType != null &&
              !listing.isVendor &&
              !listing.isPackage &&
              (listing.sellingPrice != null || listing.bookingPrice != null))
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                if (listing.sellingPrice != null)
                  _Price(label: 'Buy from', value: listing.sellingPrice),
                if (listing.bookingPrice != null)
                  _Price(label: 'Book from', value: listing.bookingPrice),
              ],
            )
          else
            _Price(
              label: listing.displayPrice == null ? 'Pricing' : 'Starting from',
              value: listing.displayPrice,
            ),
        ],
      ),
    );
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: sideBySide
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 122, child: photo),
                    Expanded(child: information),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  photo,
                  Expanded(child: information),
                ],
              ),
      ),
    );
  }
}

class _Price extends StatelessWidget {
  const _Price({required this.label, this.value});
  final String label;
  final double? value;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 9, color: AppColors.muted)),
      const SizedBox(height: 4),
      PriceDisplay(value: value),
    ],
  );
}
