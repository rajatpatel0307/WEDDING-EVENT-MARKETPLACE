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
          borderRadius: BorderRadius.circular(18),
          child: ColoredBox(
            color: AppColors.surface,
            child: SizedBox(
              height: (MediaQuery.sizeOf(context).height * .28).clamp(
                190.0,
                280.0,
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
                            fit: BoxFit.contain,
                            iconOnlyFallback: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(top: 10, right: 10, child: widget.wishlistAction),
                  if (widget.images.isNotEmpty)
                    Positioned(
                      bottom: 12,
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
  const ServiceDetailPanel({super.key, this.title, required this.child});
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.heading,
                ),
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
    return ServiceDetailPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (prices.isEmpty) const PriceDisplay(),
          LayoutBuilder(
            builder: (context, bounds) => Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final price in prices)
                  SizedBox(
                    width:
                        prices.length > 1 &&
                            MediaQuery.textScalerOf(context).scale(12) < 17
                        ? (bounds.maxWidth - 12) / 2
                        : bounds.maxWidth,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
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
                          const SizedBox(height: 7),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: PriceDisplay(value: price.$2, large: true),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (service.pricingType != null) ...[
            const SizedBox(height: 12),
            Text(switch (service.pricingType) {
              'CustomQuote' => 'Pricing is tailored to your requirements.',
              'Fixed' => 'Fixed price',
              'PerDay' => 'Price per day',
              'PerHour' => 'Price per hour',
              'PerPerson' => 'Price per person',
              _ => service.pricingType!,
            }, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
          if (service.canSell || service.canBook) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (service.canSell)
                  Text(
                    service.offer!.sell!.stock <= 5
                        ? 'Only ${service.offer!.sell!.stock} left in stock'
                        : 'In stock',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.workspacePrimary,
                    ),
                  ),
                if (service.canBook)
                  const Text(
                    'Available for booking',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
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
      minimumSize: const Size(0, 50),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
    final book = service.canSell
        ? OutlinedButton(
            onPressed: onBook,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 50),
              side: const BorderSide(color: AppColors.primary),
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              service.offer == null ? 'Request a booking' : 'Book now',
              textAlign: TextAlign.center,
            ),
          )
        : FilledButton(
            onPressed: onBook,
            style: style,
            child: Text(
              service.offer == null ? 'Request a booking' : 'Book now',
              textAlign: TextAlign.center,
            ),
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
          Text(adding ? 'Adding…' : 'Add to cart', textAlign: TextAlign.center),
        ],
      ),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, bounds) {
              if (!service.canBook) return buy;
              if (!service.canSell) return book;
              if (MediaQuery.textScalerOf(context).scale(12) > 17) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [book, const SizedBox(height: 10), buy],
                );
              }
              return Row(
                children: [
                  Expanded(child: book),
                  const SizedBox(width: 12),
                  Expanded(child: buy),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
