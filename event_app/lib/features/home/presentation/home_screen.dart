import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/website_header.dart';
import '../../../design_system/components/ui_components.dart';
import '../../marketplace/marketplace.dart';
import '../../marketplace/marketplace_ui.dart';
import 'home_providers.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_editorial_sections.dart';
import 'widgets/home_category_carousel.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collections = ref.watch(homeCollectionsProvider);
    final catalog = ref.watch(catalogProvider);
    final selected = ref.watch(selectedLocationProvider);
    final locations = ref.watch(locationsProvider);
    final vendorCategory = ref.watch(homeVendorCategoryProvider);
    final vendors = ref.watch(homeFilteredVendorsProvider);
    final categories =
        catalog.asData?.value.categories ?? <MarketplaceCategory>[];
    final cities = locations.asData?.value ?? <MarketplaceLocation>[];
    final requestedCategory = ref.watch(exploreFiltersProvider).category;
    void explore(String type) {
      ref.read(exploreFiltersProvider.notifier).openType(type);
      context.go('/explore');
    }

    void venue() {
      final category = catalog.asData?.value.categories
          .where((c) => c.name == 'Venue & Location')
          .firstOrNull;
      if (category != null) {
        ref.read(exploreFiltersProvider.notifier).openCategory(category.id);
      }
      context.go('/explore');
    }

    Widget collection(Widget Function(HomeCollections) builder) =>
        collections.when(
          loading: () => const LoadingSkeleton(count: 1),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(homeCollectionsProvider),
          ),
          data: builder,
        );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(catalogProvider);
              ref.invalidate(homeCollectionsProvider);
              ref.invalidate(homeFilteredVendorsProvider);
              try {
                await ref.read(homeCollectionsProvider.future);
              } catch (_) {
                /* Section renders its controlled error. */
              }
            },
            child: ListView(
              key: const PageStorageKey('home-scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const WebsiteHeader(),
                HomeHero(
                  viewportHeight: viewport.maxHeight,
                  animate: ref.watch(heroVideoEnabledProvider),
                  onExplore: () => explore('vendors'),
                  onVenue: venue,
                  onSearch: () {
                    final category = ref.read(exploreFiltersProvider).category;
                    ref
                        .read(exploreFiltersProvider.notifier)
                        .openCategory(category);
                    context.go('/explore');
                  },
                  categoryPicker: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const ValueKey('hero-category'),
                      value: categories.any((c) => c.id == requestedCategory)
                          ? requestedCategory
                          : '',
                      isDense: true,
                      isExpanded: true,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        color: AppColors.stoneInk,
                      ),
                      icon: const Icon(AppIcons.chevron, size: 15),
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text(
                            catalog.isLoading
                                ? 'Loading categories...'
                                : catalog.hasError
                                ? 'Categories unavailable'
                                : 'All categories',
                          ),
                        ),
                        for (final c in categories)
                          DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: catalog.hasValue
                          ? (value) => ref
                                .read(exploreFiltersProvider.notifier)
                                .update(category: value)
                          : null,
                    ),
                  ),
                  locationPicker: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const ValueKey('hero-location'),
                      value: cities.any((c) => c.id == selected?.id)
                          ? selected!.id
                          : '',
                      isDense: true,
                      isExpanded: true,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        color: AppColors.stoneInk,
                      ),
                      icon: const Icon(AppIcons.chevron, size: 15),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All locations'),
                        ),
                        for (final c in cities)
                          DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              '${c.city}, ${c.state}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => ref
                          .read(selectedLocationProvider.notifier)
                          .select(
                            locations.asData?.value
                                .where((c) => c.id == value)
                                .firstOrNull,
                          ),
                    ),
                  ),
                ),
                const HomeTrustStrip(),
                _Section(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 28,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WebsiteSectionHeading(
                        eyebrow: 'EVERY DETAIL, BEAUTIFULLY CONNECTED',
                        title: 'Your celebration, your way.',
                        description:
                            'Find everything that makes your day yours.',
                        actionLabel: 'All categories',
                        onAction: () => context.push('/categories'),
                      ),
                      collections.when(
                        loading: () => const LoadingSkeleton(
                          key: ValueKey('home-categories-loading'),
                          count: 1,
                        ),
                        error: (e, _) => ErrorState(
                          error: e,
                          onRetry: () =>
                              ref.invalidate(homeCollectionsProvider),
                        ),
                        data: (data) => data.categories.isEmpty
                            ? const EmptyState(
                                title: 'Our service collection is growing.',
                                message: 'Check back for approved listings as our community grows.',
                              )
                            : HomeCategoryCarousel(
                                categories: data.categories,
                                animate: ref.watch(
                                  homeCategoryMotionEnabledProvider,
                                ),
                                onSelected: (c) {
                                  ref
                                      .read(exploreFiltersProvider.notifier)
                                      .openCategory(c.id, type: 'vendors');
                                  context.go('/explore');
                                },
                              ),
                      ),
                    ],
                  ),
                ),
                _Section(
                  border: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WebsiteSectionHeading(
                        eyebrow: 'FIND YOUR SETTING',
                        title: 'Places to fall in love with.',
                        description:
                            'Beautiful spaces for your kind of celebration.',
                        actionLabel: 'View more venues',
                        onAction: venue,
                      ),
                      collection(
                        (data) => _ListingCarousel(
                          scrollId: 'home-venues-${selected?.id ?? 'all'}',
                          items: data.venues,
                          empty: 'Beautiful spaces are on their way.',
                        ),
                      ),
                    ],
                  ),
                ),
                _Section(
                  color: AppColors.warmSurface,
                  border: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WebsiteSectionHeading(
                        eyebrow: 'MEET YOUR PEOPLE',
                        title: 'The team behind your day.',
                        description:
                            'Find professionals who understand your vision.',
                        actionLabel: 'View more vendors',
                        onAction: () => explore('vendors'),
                      ),
                      SingleChildScrollView(
                        key: const PageStorageKey('home-vendor-category-tabs'),
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final tab in [
                              const MarketplaceCategory(
                                id: '',
                                name: 'All professionals',
                              ),
                              ...?collections.asData?.value.categories,
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 7),
                                child: ChoiceChip(
                                  label: Text(tab.name),
                                  selected: vendorCategory == tab.id,
                                  labelStyle: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11,
                                    color: vendorCategory == tab.id
                                        ? AppColors.surface
                                        : AppColors.muted,
                                  ),
                                  showCheckmark: false,
                                  selectedColor: AppColors.primary,
                                  backgroundColor: AppColors.surface,
                                  side: BorderSide(
                                    color: vendorCategory == tab.id
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  shape: const StadiumBorder(),
                                  onSelected: (_) => ref
                                      .read(homeVendorCategoryProvider.notifier)
                                      .select(tab.id),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      vendors.when(
                        loading: () => const LoadingSkeleton(count: 1),
                        error: (e, _) => ErrorState(
                          error: e,
                          onRetry: () =>
                              ref.invalidate(homeFilteredVendorsProvider),
                        ),
                        data: (items) => _ListingCarousel(
                          scrollId:
                              'home-vendors-${selected?.id ?? 'all'}-${vendorCategory.isEmpty ? 'all' : vendorCategory}',
                          items: items,
                          empty: 'Your dream team is taking shape.',
                        ),
                      ),
                    ],
                  ),
                ),
                HomeHowItWorks(onExplore: () => explore('vendors')),
                _Section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WebsiteSectionHeading(
                        eyebrow: 'BEAUTIFULLY BUNDLED',
                        title: 'More magic, brought together.',
                        description:
                            'Thoughtful packages for the moments that matter.',
                        actionLabel: 'View more packages',
                        onAction: () => explore('packages'),
                      ),
                      collection(
                        (data) => _ListingCarousel(
                          scrollId: 'home-packages-${selected?.id ?? 'all'}',
                          items: data.packages,
                          empty: 'Thoughtful packages are being prepared.',
                        ),
                      ),
                      const SizedBox(height: 21),
                      const Text(
                        'Review each package’s inclusions before you choose.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                HomeWhyChooseUs(
                  image: categories
                      .where((category) => category.name == 'Decoration')
                      .firstOrNull
                      ?.image,
                ),
                _Section(
                  color: AppColors.testimonialTint,
                  border: true,
                  child: Column(
                    children: [
                      const WebsiteSectionHeading(
                        eyebrow: 'MOMENTS THAT MATTER',
                        title: 'From our community, with love.',
                        description: 'Real experiences. Beautiful beginnings.',
                      ),
                      collection(
                        (data) => data.stories.isEmpty
                            ? const EmptyState(
                                title: 'New possibilities are on their way.',
                                message: 'Check back for approved listings as our community grows.',
                              )
                            : HomeStories(stories: data.stories),
                      ),
                    ],
                  ),
                ),
                if (collections.asData?.value.offers.isNotEmpty ?? false)
                  _Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const WebsiteSectionHeading(
                          eyebrow: 'A LITTLE MORE TO CELEBRATE',
                          title: 'A lovely day. ',
                          emphasis: 'A little extra delight.',
                          description: 'Explore current offers from our wedding community.',
                        ),
                        for (final offer in collections.asData!.value.offers)
                          HomeOfferCard(offer: offer),
                      ],
                    ),
                  ),
                _Section(
                  child: HomeCallToAction(
                    onVendors: () => explore('vendors'),
                    onVenue: venue,
                    onRegisterVendor: () =>
                        context.push('/auth/signup?role=vendor'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.child,
    this.color,
    this.border = false,
    this.padding,
  });
  final Widget child;
  final Color? color;
  final bool border;
  final EdgeInsets? padding;
  @override
  Widget build(BuildContext context) => Container(
    color: color,
    child: Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 1320),
        padding: padding ?? const EdgeInsets.fromLTRB(16, 28, 16, 20),
        decoration: border
            ? const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.sectionBorder)),
              )
            : null,
        child: child,
      ),
    ),
  );
}

class _ListingCarousel extends StatefulWidget {
  const _ListingCarousel({
    required this.scrollId,
    required this.items,
    required this.empty,
  });
  final String scrollId;
  final List<MarketplaceListing> items;
  final String empty;
  @override
  State<_ListingCarousel> createState() => _ListingCarouselState();
}

class _ListingCarouselState extends State<_ListingCarousel> {
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void didUpdateWidget(covariant _ListingCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollId != widget.scrollId ||
        oldWidget.items.firstOrNull?.id != widget.items.firstOrNull?.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return items.isEmpty
        ? EmptyState(
            title: widget.empty,
            message: 'Check back for approved listings as our community grows.',
          )
        : LayoutBuilder(
            builder: (context, bounds) {
              final scaled = MediaQuery.textScalerOf(context).scale(12) > 19;
              final available = bounds.maxWidth - 8;
              final width = scaled ? available : (available - 10.5) / 2;
              return SingleChildScrollView(
                key: PageStorageKey(widget.scrollId),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < items.length; index++) ...[
                        if (index > 0) const SizedBox(width: 10.5),
                        SizedBox(
                          width: width,
                          child: items[index].isPackage
                              ? PackageCard(
                                  home: true,
                                  listing: items[index],
                                  onTap: () =>
                                      openListing(context, items[index]),
                                )
                              : VendorCard(
                                  vendor: items[index],
                                  compact: true,
                                  onTap: () =>
                                      openListing(context, items[index]),
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
  }
}
