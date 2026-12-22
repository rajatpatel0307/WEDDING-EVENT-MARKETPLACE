import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_image.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../marketplace.dart';
import '../../../wishlist/wishlist_ui.dart';

class MarketplaceNetworkImage extends ConsumerWidget {
  const MarketplaceNetworkImage({
    super.key,
    this.url,
    this.label,
    this.aspectRatio = 1.8,
    this.cloudinaryOnly = false,
    this.iconOnlyFallback = false,
    this.fit = BoxFit.cover,
  });
  final String? url, label;
  final bool cloudinaryOnly;
  final bool iconOnlyFallback;
  final double aspectRatio;
  final BoxFit fit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolved = cloudinaryOnly
        ? categoryImageUrl(url)
        : ref.watch(appConfigProvider).mediaUrl(url);
    Widget fallback() => ColoredBox(
      color: AppColors.imagePlaceholder,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(7),
          child: iconOnlyFallback
              ? const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Icon(
                    AppIcons.image,
                    size: 30,
                    color: AppColors.imagePlaceholderText,
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AppIcons.image,
                      size: 30,
                      color: AppColors.imagePlaceholderText,
                    ),
                    if (!iconOnlyFallback) const SizedBox(height: 7),
                    if (!iconOnlyFallback)
                      const Text(
                        'Photography coming soon',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          color: AppColors.imagePlaceholderText,
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
    return Semantics(
      label: label,
      image: true,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: resolved == null
            ? fallback()
            : CachedNetworkImage(
                imageUrl: resolved,
                fit: fit,
                memCacheWidth: 1000,
                placeholder: (_, _) => fallback(),
                errorWidget: (_, _, _) => cloudinaryOnly || iconOnlyFallback
                    ? fallback()
                    : Image.asset(AppAssets.logo, fit: BoxFit.contain),
              ),
      ),
    );
  }
}

class PriceDisplay extends StatelessWidget {
  const PriceDisplay({super.key, this.value, this.label, this.large = false});
  final double? value;
  final String? label;
  final bool large;
  @override
  Widget build(BuildContext context) => Text(
    value == null
        ? 'Price unavailable'
        : '${label == null ? '' : '$label '}${NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(value)}',
    style: TextStyle(
      fontFamily: large ? AppTypography.serif : AppTypography.sans,
      fontFamilyFallback: const ['Gelasio'],
      fontSize: large ? 30 : 14,
      fontWeight: FontWeight.w500,
      color: AppColors.price,
      height: 1.2,
    ),
  );
}

class RatingWidget extends StatelessWidget {
  const RatingWidget({
    super.key,
    this.rating,
    this.reviews = 0,
    this.stacked = false,
    this.filled = false,
  });
  final double? rating;
  final int reviews;
  final bool stacked;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    if (reviews <= 0 || rating == null) {
      return const Text(
        'No reviews yet',
        style: TextStyle(fontSize: 10, color: AppColors.muted),
      );
    }
    final score = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          filled ? Icons.star : AppIcons.star,
          size: 12,
          color: AppColors.rating,
        ),
        const SizedBox(width: 3.5),
        Text(
          rating!.toStringAsFixed(1),
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
    final count = Text(
      '($reviews ${reviews == 1 ? 'review' : 'reviews'})',
      style: const TextStyle(fontSize: 10, color: AppColors.muted),
    );
    return Semantics(
      label: '$rating out of 5 from $reviews reviews',
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [score, count],
            )
          : Wrap(
              spacing: 3.5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [score, count],
            ),
    );
  }
}

class ServiceCard extends ConsumerWidget {
  const ServiceCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.home = false,
  });
  final MarketplaceListing listing;
  final VoidCallback onTap;
  final bool home;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    decoration: const BoxDecoration(
      borderRadius: AppRadius.card,
      boxShadow: AppShadows.card,
    ),
    child: Card(
      shape: home
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.homeBorder),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                MarketplaceNetworkImage(
                  url: listing.image,
                  label: listing.name,
                  aspectRatio: home ? 1.4 : 1.5,
                  iconOnlyFallback: home,
                ),
                if (!home)
                  Positioned(
                    top: 3.5,
                    right: 3.5,
                    child: MarketplaceWishlistButton(
                      id: listing.id,
                      type: listing.isVendor ? 'Vendor' : 'Service',
                    ),
                  ),
                if (listing.featured)
                  const Positioned(
                    left: 6,
                    top: 6,
                    child: _CardBadge(label: 'Featured', primary: true),
                  ),
                if (listing.verified)
                  const Positioned(
                    left: 6,
                    bottom: 6,
                    child: _CardBadge(label: 'Verified vendor'),
                  ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(home ? 11 : 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (listing.category ??
                            (listing.isVendor
                                ? 'Wedding professional'
                                : listing.type))
                        .toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: home ? 8.5 : 8,
                      fontWeight: home ? FontWeight.w600 : FontWeight.w400,
                      letterSpacing: .6,
                      color: AppColors.eyebrow,
                    ),
                  ),
                  const SizedBox(height: 3.5),
                  Text(
                    listing.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: home
                        ? const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                            color: AppColors.heading,
                          )
                        : AppTypography.display.copyWith(
                            fontSize: AppTypography.cardTitle,
                            fontWeight: FontWeight.bold,
                            height: 1.375,
                            color: AppColors.homeText,
                          ),
                  ),
                  if (listing.city?.isNotEmpty ?? false)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3.5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            AppIcons.location,
                            size: 11,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 3.5),
                          Expanded(
                            child: Text(
                              listing.city!,
                              style: TextStyle(
                                fontSize: home ? 11 : 10,
                                height: 1.375,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (listing.hasReviewSummary)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5.25),
                      child: RatingWidget(
                        rating: listing.rating,
                        reviews: listing.reviews,
                        stacked: false,
                      ),
                    ),
                  if (listing.capacity != null)
                    Text(
                      'Up to ${listing.capacity}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                  const SizedBox(height: 7),
                  const Divider(height: 1, color: AppColors.rule),
                  const SizedBox(height: 7),
                  if (listing.offerType != null &&
                      !listing.isVendor &&
                      !listing.isPackage) ...[
                    if (listing.sellingPrice == null &&
                        listing.bookingPrice == null)
                      const PriceDisplay()
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (listing.sellingPrice != null)
                            Expanded(
                              child: _OfferPrice(
                                label: 'Buy from',
                                value: listing.sellingPrice!,
                              ),
                            ),
                          if (listing.sellingPrice != null &&
                              listing.bookingPrice != null)
                            const SizedBox(width: 6),
                          if (listing.bookingPrice != null)
                            Expanded(
                              child: _OfferPrice(
                                label: 'Book from',
                                value: listing.bookingPrice!,
                              ),
                            ),
                        ],
                      ),
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                listing.displayPrice == null
                                    ? 'Pricing'
                                    : 'Starting from',
                                style: const TextStyle(
                                  fontSize: 8,
                                  color: Color(0xFFA18B81),
                                ),
                              ),
                              PriceDisplay(value: listing.displayPrice),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFF5EEEA),
                            border: Border.all(color: const Color(0xFFE7DAD1)),
                          ),
                          child: const Icon(
                            AppIcons.arrow,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OfferPrice extends StatelessWidget {
  const _OfferPrice({required this.label, required this.value});
  final String label;
  final double value;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(5.25),
    decoration: BoxDecoration(
      color: AppColors.authInvite,
      borderRadius: AppRadius.control,
      border: Border.all(color: AppColors.rule),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 9, color: AppColors.eyebrow),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: PriceDisplay(value: value),
        ),
      ],
    ),
  );
}

class _CardBadge extends StatelessWidget {
  const _CardBadge({required this.label, this.primary = false});
  final String label;
  final bool primary;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 1.75),
    decoration: BoxDecoration(
      color: primary ? AppColors.primary : AppColors.ctaText,
      borderRadius: const BorderRadius.all(Radius.circular(3)),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 8,
        color: primary ? AppColors.surface : const Color(0xFF6A634D),
      ),
    ),
  );
}

class VendorCard extends StatelessWidget {
  const VendorCard({
    super.key,
    required this.vendor,
    required this.onTap,
    this.compact = false,
  });
  final MarketplaceListing vendor;
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) =>
      ServiceCard(listing: vendor, onTap: onTap, home: compact);
}

class PackageCard extends StatelessWidget {
  const PackageCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.home = false,
  });
  final MarketplaceListing listing;
  final VoidCallback onTap;
  final bool home;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MarketplaceNetworkImage(
            url: listing.image,
            label: listing.name,
            aspectRatio: 1.8,
          ),
          Padding(
            padding: EdgeInsets.all(home ? 11 : 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (listing.vendor != null)
                  Text(
                    listing.vendor!,
                    style: const TextStyle(
                      fontSize: 8,
                      color: AppColors.eyebrow,
                    ),
                  ),
                const SizedBox(height: 3.5),
                Text(
                  listing.name,
                  maxLines: home ? 2 : null,
                  overflow: home ? TextOverflow.ellipsis : TextOverflow.clip,
                  style: home
                      ? const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                          color: AppColors.heading,
                        )
                      : AppTypography.display.copyWith(fontSize: 12.25),
                ),
                const SizedBox(height: 3.5),
                PriceDisplay(value: listing.displayPrice),
                if (listing.description != null)
                  Text(
                    listing.description!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.375,
                      color: AppColors.muted,
                    ),
                  ),
                if (listing.inclusions.isNotEmpty) ...[
                  const Divider(color: AppColors.rule),
                  for (final name in listing.inclusions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3.5),
                      child: Text(
                        '✓ $name',
                        style: const TextStyle(fontSize: 10, height: 1.375),
                      ),
                    ),
                ],
                const SizedBox(height: 7),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5.25,
                        vertical: 7,
                      ),
                      minimumSize: const Size(44, 44),
                      textStyle: const TextStyle(fontSize: 11),
                    ),
                    child: const Text('View package ↗'),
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

class MarketplaceCategoryCard extends StatelessWidget {
  const MarketplaceCategoryCard({
    super.key,
    required this.category,
    required this.onTap,
    this.compact = false,
  });
  final MarketplaceCategory category;
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: AppRadius.photo,
    child: Material(
      color: AppColors.imagePlaceholder,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MarketplaceNetworkImage(
              url: category.image,
              label: category.name,
              cloudinaryOnly: true,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Color(0xD9000000),
                    Color(0x4D000000),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              left: compact ? 10 : 14,
              right: compact ? 10 : 14,
              bottom: compact ? 10 : 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    maxLines: compact ? 3 : null,
                    overflow: compact
                        ? TextOverflow.ellipsis
                        : TextOverflow.clip,
                    style: AppTypography.display.copyWith(
                      fontSize: compact ? 14 : 17,
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'EXPLORE ↗',
                    style: TextStyle(
                      fontSize: compact ? 9 : 10,
                      letterSpacing: .5,
                      color: AppColors.amberBorder,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ResponsiveCards extends StatelessWidget {
  const ResponsiveCards({
    super.key,
    required this.children,
    this.minimumWidth = 160,
  });
  final List<Widget> children;
  final double minimumWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final minimum = MediaQuery.textScalerOf(context).scale(12) > 19
          ? minimumWidth * 1.5
          : minimumWidth;
      final count = ((bounds.maxWidth + 10.5) / (minimum + 10.5)).floor().clamp(
        1,
        4,
      );
      final width = (bounds.maxWidth - 10.5 * (count - 1)) / count;
      return Wrap(
        spacing: 10.5,
        runSpacing: 14,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});
  final MarketplaceReview review;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: AppSpace.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(review.customer, style: Theme.of(context).textTheme.titleSmall),
          Text('${review.rating?.toStringAsFixed(1) ?? '—'} / 5'),
          if (review.title != null)
            Text(review.title!, style: Theme.of(context).textTheme.titleSmall),
          if (review.text != null) Text(review.text!),
          if (review.verified)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: StatusBadge(label: 'Verified review', positive: true),
            ),
        ],
      ),
    ),
  );
}
