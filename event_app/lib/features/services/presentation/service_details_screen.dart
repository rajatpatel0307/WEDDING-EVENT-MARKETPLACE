import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:event_app/design_system/theme/app_theme.dart';
import 'package:event_app/features/marketplace/marketplace_ui.dart';
import 'package:event_app/design_system/components/ui_components.dart';
import 'package:event_app/features/marketplace/marketplace.dart';

import 'widgets/service_availability.dart';
import 'widgets/service_product_widgets.dart';
import '../../../shared/widgets/website_header.dart';
import '../../../core/presentation/app_feedback.dart';
import '../../../shared/widgets/workspace_widgets.dart' show workspaceError;
import '../../auth/auth_ui.dart';
import '../../cart/cart_ui.dart';
import '../../checkout/checkout_ui.dart';
import '../../customer_workspace/customer_workspace_ui.dart';
import '../../wishlist/wishlist_ui.dart';
import '../../chat/chat_ui.dart';

void _openBooking(
  BuildContext context,
  WidgetRef ref,
  MarketplaceListing service,
  String package,
) {
  final event = ref.read(selectedCustomerEventProvider);
  context.push(
    Uri(
      path: '/services/${service.id}/book',
      queryParameters: {
        if (package.isNotEmpty) 'package': package,
        if (event.isNotEmpty) 'event': event,
      },
    ).toString(),
  );
}

class ServiceDetailsScreen extends ConsumerWidget {
  const ServiceDetailsScreen({
    super.key,
    required this.id,
    this.packageId = '',
  });
  final String id;
  final String packageId;

  Future<void> _addToCart(
    BuildContext context,
    WidgetRef ref,
    MarketplaceListing service,
  ) async {
    final user = ref.read(authSessionProvider).asData?.value;
    if (user == null) {
      context.push(
        Uri(
          path: '/auth/login',
          queryParameters: {'redirect': '/services/${service.id}'},
        ).toString(),
      );
      return;
    }
    if (user.role != 'Customer') {
      showAppSnackbar(
        context,
        'Use a customer account to add items to your cart.',
      );
      return;
    }
    if (!service.canSell) return;
    final option = service.offer!.sell!;
    final added = await ref
        .read(cartControllerProvider.notifier)
        .add(
          service.id,
          stock: option.stock,
          minimum: option.minimum,
          maximum: option.maximum ?? 999,
        );
    if (!context.mounted) return;
    final error = ref.read(cartControllerProvider).error;
    if (!added && error == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      AppSnackBar(
        content: Text(added ? 'Added to cart' : workspaceError(error)),
        action: SnackBarAction(
          label: 'View cart',
          onPressed: () => context.push('/cart'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(serviceDetailsProvider(id));
    final service = details.asData?.value.service;
    final mutation = ref.watch(cartControllerProvider);
    final purchase = ref.watch(purchaseFlowProvider);
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(WebsiteHeader.heightFor(ref)),
        child: const SafeArea(child: WebsiteHeader(showBack: true)),
      ),
      body: SafeArea(
        child: PageBody(
          child: details.when(
            loading: () => const SingleChildScrollView(
              padding: AppSpace.page,
              child: LoadingSkeleton(),
            ),
            error: (e, _) => SingleChildScrollView(
              child: ErrorState(
                error: e,
                onRetry: () => ref.invalidate(serviceDetailsProvider(id)),
              ),
            ),
            data: (details) =>
                _ServiceBody(details: details, packageId: packageId),
          ),
        ),
      ),
      bottomNavigationBar:
          service == null || (!service.canBook && !service.canSell)
          ? null
          : ServicePurchaseBar(
              service: service,
              onBook: () => _openBooking(context, ref, service, packageId),
              adding: mutation.busy,
              onBuy:
                  mutation.busy ||
                      mutation.unknown ||
                      purchase.busy ||
                      purchase.unknown
                  ? null
                  : () => _addToCart(context, ref, service),
            ),
    );
  }
}

class _ServiceBody extends ConsumerStatefulWidget {
  const _ServiceBody({required this.details, this.packageId = ''});
  final ServiceDetails details;
  final String packageId;

  @override
  ConsumerState<_ServiceBody> createState() => _ServiceBodyState();
}

class _ServiceBodyState extends ConsumerState<_ServiceBody> {
  final _overview = GlobalKey();
  final _information = GlobalKey();
  final _reviews = GlobalKey();

  void _showSection(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: .02,
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    final packageId = widget.packageId;
    final service = details.service;
    final images =
        (details.gallery.isNotEmpty
                ? details.gallery.map((image) => image.url)
                : [if (service.image != null) service.image!])
            .where((url) => url.trim().isNotEmpty)
            .toSet()
            .toList(growable: false);
    void book([String package = '']) {
      _openBooking(context, ref, service, package);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServicePhotoGallery(
            key: ValueKey('${service.id}:${images.join('|')}'),
            images: images,
            name: service.name,
            wishlistAction: MarketplaceWishlistButton(
              id: service.id,
              type: 'Service',
            ),
          ),
          const SizedBox(height: 16),
          ServiceDetailPanel(
            key: _overview,
            child: ServiceOverview(
              service: service,
              onReviews: () => _showSection(_reviews),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final section in [
                    ('Overview', AppIcons.grid, _overview),
                    ('Details', AppIcons.document, _information),
                    ('Reviews', AppIcons.star, _reviews),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(
                          section.$2,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        label: Text(section.$1),
                        onPressed: () => _showSection(section.$3),
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 8,
                        ),
                        labelStyle: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        shape: const StadiumBorder(),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(key: _information),
          if (service.vendor != null)
            ServiceDetailPanel(
              title: 'Sold & provided by',
              icon: AppIcons.store,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.blush,
                      child: Icon(
                        AppIcons.store,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      service.vendor!,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Meet the vendor',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                    trailing: const Icon(AppIcons.arrow, size: 18),
                    onTap: service.vendorId == null
                        ? null
                        : () => context.push(
                            '/vendors/${Uri.encodeComponent(service.vendorId!)}',
                          ),
                  ),
                  if (service.vendorId != null) ...[
                    const SizedBox(height: 12),
                    StartConversationButton(
                      contextData: {
                        'vendorId': service.vendorId,
                        'serviceId': service.id,
                        if (packageId.isNotEmpty) 'packageId': packageId,
                      },
                    ),
                  ],
                ],
              ),
            ),
          if (service.description?.isNotEmpty ?? false) ...[
            ServiceDetailPanel(
              title: 'About this listing',
              icon: AppIcons.document,
              child: Text(
                service.description!,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.75,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
          if (details.items.isNotEmpty)
            ServiceDetailPanel(
              title: 'Inclusions & options',
              icon: AppIcons.check,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in details.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (item.description != null) ...[
                            const SizedBox(height: 5),
                            Text(
                              item.description!,
                              style: const TextStyle(fontSize: 12, height: 1.5),
                            ),
                          ],
                          const SizedBox(height: 7),
                          if (item.included)
                            const StatusBadge(label: 'Included', positive: true)
                          else
                            PriceDisplay(value: item.price),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (details.packages.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 14),
              child: Text(
                'Available packages',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            for (final package in details.packages)
              ServiceDetailPanel(
                title: package.name,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PriceDisplay(value: package.price),
                    if (service.canBook)
                      TextButton(
                        onPressed: () => book(package.id),
                        child: const Text('Book this package'),
                      ),
                    if (package.description != null) Text(package.description!),
                    for (final item in package.inclusions)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.sm),
                        child: Text(
                          '• ${item.name}${item.quantity == null ? '' : ' · ${item.quantity} ${item.unit ?? ''}'}${item.description == null ? '' : '\n${item.description}'}',
                        ),
                      ),
                  ],
                ),
              ),
          ],
          if (service.canBook)
            ServiceDetailPanel(
              child: ServiceAvailability(serviceId: service.id),
            ),
          ServiceDetailPanel(
            key: _reviews,
            title: 'Ratings & reviews',
            icon: AppIcons.star,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RatingWidget(
                  rating: service.rating,
                  reviews: service.reviews,
                  filled: true,
                ),
                const SizedBox(height: 12),
                if (details.reviews.isEmpty)
                  const Text(
                    'No written reviews yet.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                for (final review in details.reviews)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ReviewCard(review: review),
                  ),
              ],
            ),
          ),
          if (details.cancellation.isNotEmpty ||
              details.refund.isNotEmpty ||
              details.terms.isNotEmpty)
            ServiceDetailPanel(
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text(
                  'Cancellation & policies',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                children: [
                  for (final policy in [
                    if (details.cancellation.isNotEmpty)
                      'Cancellation: ${details.cancellation}',
                    if (details.refund.isNotEmpty) 'Refund: ${details.refund}',
                    if (details.terms.isNotEmpty) details.terms,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          policy,
                          style: const TextStyle(fontSize: 12, height: 1.6),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (!service.canBook && !service.canSell)
            const Text(
              'This listing is currently unavailable for online booking or purchase.',
            ),
          const SizedBox(height: AppSpace.lg),
        ],
      ),
    );
  }
}

class PackageResolutionScreen extends ConsumerWidget {
  const PackageResolutionScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(packageServiceProvider(id))
      .when(
        loading: () => const Scaffold(
          body: SafeArea(
            child: LoadingIndicator(label: 'Finding package details'),
          ),
        ),
        error: (e, _) => Scaffold(
          appBar: const MarryNestAppBar(title: 'Package details'),
          body: ErrorState(
            error: e,
            onRetry: () => ref.invalidate(packageServiceProvider(id)),
          ),
        ),
        data: (serviceId) => ServiceDetailsScreen(id: serviceId, packageId: id),
      );
}
