import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../chat/chat_ui.dart';
import '../../../marketplace/marketplace.dart';
import '../../../marketplace/marketplace_ui.dart';

class WishlistCard extends StatelessWidget {
  const WishlistCard({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onRemove,
    required this.onExplore,
    this.error,
  });
  final MarketplaceListing item;
  final VoidCallback? onOpen, onRemove, onExplore;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final vendorId = item.vendorId ?? item.savedTargetId;
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                MarketplaceNetworkImage(
                  url: item.isVendor && item.coverImage?.isNotEmpty == true
                      ? item.coverImage
                      : item.image,
                  label: item.name,
                  aspectRatio: 1.45,
                  iconOnlyFallback: true,
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    key: ValueKey('remove-wishlist-${item.id}'),
                    tooltip: 'Remove ${item.name} from wishlist',
                    onPressed: onRemove,
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!item.isVendor) ...[
                      Text(
                        (item.category ?? item.type).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 7.5,
                          letterSpacing: .45,
                          color: AppColors.eyebrow,
                        ),
                      ),
                      if (item.offerType != null) ...[
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.authInvite,
                            border: Border.all(color: AppColors.rule),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            switch (item.offerType) {
                              'Book' => 'For booking',
                              'Sell' => 'For purchase',
                              _ => 'Buy or book',
                            },
                            style: const TextStyle(
                              fontSize: 8,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                    ],
                    Text(
                      item.name,
                      style: AppTypography.display.copyWith(
                        fontSize: 13,
                        height: 1.3,
                        color: AppColors.homeText,
                      ),
                    ),
                    if (item.city?.isNotEmpty == true ||
                        (!item.isVendor &&
                            item.vendor?.isNotEmpty == true)) ...[
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            AppIcons.location,
                            size: 11,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              [
                                if (item.city?.isNotEmpty == true) item.city!,
                                if (!item.isVendor &&
                                    item.vendor?.isNotEmpty == true)
                                  'by ${item.vendor}',
                              ].join(' · '),
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.muted,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (item.hasReviewSummary) ...[
                      const SizedBox(height: 4),
                      RatingWidget(
                        rating: item.rating,
                        reviews: item.reviews,
                        filled: true,
                      ),
                    ],
                    if (item.isVendor &&
                        (item.verificationStatus == 'Approved' ||
                            item.verified)) ...[
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            AppIcons.shield,
                            size: 11,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              'Approved business${item.serviceCount == null ? '' : ' · ${item.serviceCount} ${item.serviceCount == 1 ? 'service' : 'services'}'}',
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.muted,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (!item.available) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'Currently unavailable',
                        style: TextStyle(fontSize: 10, color: AppColors.error),
                      ),
                    ],
                    const Spacer(),
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: AppColors.rule),
                    const SizedBox(height: 8),
                    if (item.isVendor) ...[
                      _WishlistPrice(
                        label: 'From',
                        value: item.displayPrice,
                        inline: true,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: StartConversationButton(
                          contextData: {'vendorId': vendorId},
                          enabled: item.available && vendorId != null,
                          label: 'Send message',
                          icon: AppIcons.mail,
                          iconSize: 15,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 8,
                            ),
                            minimumSize: const Size(44, 44),
                            textStyle: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: onExplore,
                          icon: const Icon(AppIcons.heart, size: 14),
                          label: const Text('Explore services'),
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFEDF5EF),
                            foregroundColor: const Color(0xFF35634D),
                            shape: const StadiumBorder(),
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 8,
                            ),
                            textStyle: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      if (!item.isPackage && item.sellingPrice != null)
                        _WishlistPrice(
                          label: 'Selling Price',
                          value: item.sellingPrice,
                          boxed: true,
                        ),
                      if (!item.isPackage && item.bookingPrice != null)
                        _WishlistPrice(
                          label: 'Booking Price',
                          value: item.bookingPrice,
                          boxed: true,
                        ),
                      if (item.isPackage ||
                          (item.sellingPrice == null &&
                              item.bookingPrice == null))
                        _WishlistPrice(
                          label: item.isPackage
                              ? 'Package price'
                              : 'Starting from',
                          value: item.displayPrice,
                        ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onOpen,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            foregroundColor: AppColors.primary,
                            textStyle: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10,
                            ),
                          ),
                          child: const Text('View details'),
                        ),
                      ),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        workspaceError(error),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.error,
                        ),
                      ),
                    ],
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

class _WishlistPrice extends StatelessWidget {
  const _WishlistPrice({
    required this.label,
    required this.value,
    this.inline = false,
    this.boxed = false,
  });
  final String label;
  final double? value;
  final bool inline, boxed;
  @override
  Widget build(BuildContext context) {
    final price = Text(
      value == null
          ? 'Price on request'
          : NumberFormat.currency(
              locale: 'en_IN',
              symbol: '₹',
              decimalDigits: 0,
            ).format(value),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
        height: 1.3,
      ),
    );
    final caption = Text(
      label,
      style: const TextStyle(fontSize: 9, color: AppColors.muted),
    );
    final child = inline
        ? Wrap(
            spacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [if (value != null) caption, price],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [caption, const SizedBox(height: 3), price],
          );
    if (!boxed) return child;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: AppColors.authInvite,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.rule),
      ),
      child: child,
    );
  }
}
