import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../marketplace/marketplace.dart';
import '../../../marketplace/marketplace_ui.dart';

class ServicePhotoGallery extends StatefulWidget {
  const ServicePhotoGallery({
    super.key,
    required this.images,
    required this.name,
    required this.wishlistAction,
  });
  final List<String> images;
  final String name;
  final Widget wishlistAction;

  @override
  State<ServicePhotoGallery> createState() => _ServicePhotoGalleryState();
}

class _ServicePhotoGalleryState extends State<ServicePhotoGallery> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openPhoto(String url) => showDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (context) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Close photo',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(AppIcons.close, color: Colors.white),
                ),
                Expanded(
                  child: Text(
                    widget.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 16),
              ],
            ),
            Expanded(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Center(
                  child: MarketplaceNetworkImage(
                    url: url,
                    label: widget.name,
                    fit: BoxFit.contain,
                    iconOnlyFallback: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final photos = widget.images.isEmpty ? <String?>[null] : widget.images;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: ColoredBox(
            color: AppColors.surface,
            child: SizedBox(
              height: ((MediaQuery.sizeOf(context).width - 32) / 1.32).clamp(
                210.0,
                360.0,
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: PageView.builder(
                      key: const ValueKey('service-photo-pages'),
                      controller: _controller,
                      itemCount: photos.length,
                      onPageChanged: (index) => setState(() => _index = index),
                      itemBuilder: (context, index) => Semantics(
                        label: 'Photo ${index + 1} of ${photos.length}',
                        child: InkWell(
                          onTap: photos[index] == null
                              ? null
                              : () => _openPhoto(photos[index]!),
                          child: MarketplaceNetworkImage(
                            url: photos[index],
                            label: widget.name,
                            fit: BoxFit.cover,
                            iconOnlyFallback: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(top: 10, right: 10, child: widget.wishlistAction),
                  if (widget.images.isNotEmpty)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: TextButton.icon(
                        onPressed: () => _openPhoto(widget.images[_index]),
                        icon: const Icon(AppIcons.image, size: 15),
                        label: const Text('View photos'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.black.withValues(alpha: .55),
                          textStyle: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  if (widget.images.isNotEmpty)
                    Positioned(
                      bottom: 20,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .6),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          '${_index + 1} / ${photos.length}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (photos.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Tooltip(
                message: 'View photo ${index + 1}',
                child: InkWell(
                  onTap: () => _controller.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                  ),
                  child: Container(
                    width: 48,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _index == index
                            ? AppColors.primary
                            : AppColors.border,
                        width: _index == index ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: MarketplaceNetworkImage(
                        url: photos[index],
                        label: 'Photo ${index + 1}',
                        aspectRatio: 1,
                        iconOnlyFallback: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class ServiceDetailPanel extends StatelessWidget {
  const ServiceDetailPanel({
    super.key,
    this.title,
    this.icon,
    required this.child,
  });
  final String? title;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: AppColors.primary),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      title!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.heading,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    ),
  );
}

class ServiceOverview extends StatelessWidget {
  const ServiceOverview({
    super.key,
    required this.service,
    required this.onReviews,
  });
  final MarketplaceListing service;
  final VoidCallback onReviews;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (service.category?.isNotEmpty ?? false) ...[
        Text(
          service.category!.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
      ],
      Text(
        service.name,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.25,
          letterSpacing: -.5,
          color: AppColors.heading,
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (service.city?.isNotEmpty ?? false)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  AppIcons.location,
                  size: 15,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    service.city!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          OutlinedButton.icon(
            onPressed: onReviews,
            icon: const Icon(
              Icons.star_rounded,
              size: 16,
              color: AppColors.rating,
            ),
            label: Text(
              service.reviews > 0 && service.rating != null
                  ? '${service.rating!.toStringAsFixed(1)}  (${service.reviews} ${service.reviews == 1 ? 'review' : 'reviews'})'
                  : 'No reviews yet',
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              foregroundColor: AppColors.primary,
              textStyle: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              side: const BorderSide(color: AppColors.linkBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      if (service.verified || service.capacity != null) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 10,
          children: [
            if (service.verified)
              const _ServiceFact(
                icon: AppIcons.shield,
                label: 'Verified listing',
              ),
            if (service.capacity != null)
              _ServiceFact(
                icon: AppIcons.users,
                label: 'Up to ${service.capacity} guests',
              ),
          ],
        ),
      ],
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Divider(height: 1, color: AppColors.rule),
      ),
      ServicePricing(service: service),
    ],
  );
}

class _ServiceFact extends StatelessWidget {
  const _ServiceFact({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: AppColors.primary),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ),
    ],
  );
}

class ServicePricing extends StatelessWidget {
  const ServicePricing({super.key, required this.service});
  final MarketplaceListing service;

  @override
  Widget build(BuildContext context) {
    final prices = <(String, double?)>[
      if (service.offerType != null) ...[
        if (service.sellingPrice != null) ('Buy', service.sellingPrice),
        if (service.bookingPrice != null) ('Book from', service.bookingPrice),
      ] else
        ('From', service.displayPrice),
    ];
    final pricing = switch (service.pricingType) {
      'CustomQuote' => 'Pricing is tailored to your requirements.',
      'Fixed' => 'Fixed price',
      'PerDay' => 'Price per day',
      'PerHour' => 'Price per hour',
      'PerPerson' => 'Price per person',
      _ => service.pricingType,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (prices.isEmpty) const PriceDisplay(),
              LayoutBuilder(
                builder: (context, bounds) => Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final price in prices)
                      SizedBox(
                        width:
                            prices.length > 1 &&
                                MediaQuery.textScalerOf(context).scale(12) < 17
                            ? (bounds.maxWidth - 16) / 2
                            : bounds.maxWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              price.$1,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: PriceDisplay(value: price.$2, large: true),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (pricing != null) ...[
                const SizedBox(height: 8),
                Text(
                  pricing,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
        if (service.canBook || service.canSell) ...[
          const SizedBox(height: 13),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: [
              if (service.canBook)
                const _ServiceFact(
                  icon: AppIcons.calendar,
                  label: 'Available for booking',
                ),
              if (service.canSell)
                _ServiceFact(
                  icon: AppIcons.shoppingCart,
                  label: service.offer!.sell!.stock <= 5
                      ? 'Only ${service.offer!.sell!.stock} left in stock'
                      : 'In stock',
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class ServicePurchaseBar extends StatelessWidget {
  const ServicePurchaseBar({
    super.key,
    required this.service,
    required this.onBook,
    required this.onBuy,
    this.adding = false,
  });
  final MarketplaceListing service;
  final VoidCallback onBook;
  final VoidCallback? onBuy;
  final bool adding;

  @override
  Widget build(BuildContext context) {
    if (!service.canBook && !service.canSell) return const SizedBox.shrink();
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      textStyle: const TextStyle(
        fontFamily: AppTypography.sans,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
    final bookLabel = service.offer == null ? 'Request a booking' : 'Book now';
    final book = service.canSell
        ? OutlinedButton(
            onPressed: onBook,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              side: const BorderSide(color: AppColors.primary),
              foregroundColor: AppColors.primary,
              textStyle: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(bookLabel, textAlign: TextAlign.center),
          )
        : FilledButton(
            onPressed: onBook,
            style: style,
            child: Text(bookLabel, textAlign: TextAlign.center),
          );
    final buy = FilledButton(
      onPressed: onBuy,
      style: style,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          if (adding)
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          Text(
            adding ? 'Adding\u2026' : 'Add to cart',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
    final price = service.canBook && !service.canSell
        ? service.bookingPrice ?? service.displayPrice
        : service.sellingPrice ?? service.displayPrice;
    final priceLabel = service.canBook && !service.canSell
        ? 'Book from'
        : 'Buy for';
    final priceSummary = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          priceLabel,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
        const SizedBox(height: 4),
        PriceDisplay(value: price),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.heading.withValues(alpha: .04),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final enlarged =
                      MediaQuery.textScalerOf(context).scale(12) > 17;
                  final dual = service.canBook && service.canSell;
                  final action = service.canSell ? buy : book;
                  if (enlarged) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (price != null) ...[
                          priceSummary,
                          const SizedBox(height: 12),
                        ],
                        if (dual) ...[book, const SizedBox(height: 10)],
                        action,
                      ],
                    );
                  }
                  if (!dual) {
                    return Row(
                      children: [
                        if (price != null) ...[
                          Expanded(flex: 5, child: priceSummary),
                          const SizedBox(width: 14),
                        ],
                        Expanded(flex: 6, child: action),
                      ],
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (price != null) ...[
                        Row(
                          children: [
                            Text(
                              '$priceLabel ',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                            Flexible(child: PriceDisplay(value: price)),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(child: book),
                          const SizedBox(width: 12),
                          Expanded(child: buy),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
