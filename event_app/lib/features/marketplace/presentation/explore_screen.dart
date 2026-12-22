import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/website_header.dart';
import '../../../design_system/components/ui_components.dart';
import '../marketplace.dart';
import 'listing_navigation.dart';
import 'marketplace_providers.dart';
import 'widgets/marketplace_cards.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  bool _list = false;
  Future<void> _refresh() async {
    ref.invalidate(exploreProvider);
    try {
      await ref.read(exploreProvider.future);
    } catch (_) {
      /* State renders the error. */
    }
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(exploreFiltersProvider),
        catalog = ref.watch(catalogProvider),
        results = ref.watch(exploreProvider);
    final categories =
        catalog.asData?.value.categories ?? const <MarketplaceCategory>[];
    final title =
        categories.where((c) => c.id == filters.category).firstOrNull?.name ??
        (filters.type == 'vendors'
            ? 'Meet the professionals'
            : filters.type == 'packages'
            ? 'Beautifully brought together'
            : 'Discover the possibilities');
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(WebsiteHeader.heightFor(ref)),
        child: const SafeArea(child: WebsiteHeader()),
      ),
      body: SafeArea(
        child: PageBody(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              key: const PageStorageKey('explore-scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    MediaQuery.sizeOf(context).width * .06,
                    20,
                    MediaQuery.sizeOf(context).width * .06,
                    18,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (filters.vendor.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InputChip(
                              label: Text(
                                'Services by ${filters.vendorName.isEmpty ? 'this vendor' : filters.vendorName}',
                              ),
                              onDeleted: () => ref
                                  .read(exploreFiltersProvider.notifier)
                                  .openType('services'),
                            ),
                          ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              const Text(
                                'Explore',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(width: 14),
                              for (final category in [
                                const MarketplaceCategory(
                                  id: '',
                                  name: 'All categories',
                                ),
                                ...categories,
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 7),
                                  child: ChoiceChip(
                                    label: Text(category.name),
                                    selected: filters.category == category.id,
                                    showCheckmark: false,
                                    labelStyle: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 10,
                                      color: filters.category == category.id
                                          ? Colors.white
                                          : AppColors.muted,
                                    ),
                                    onSelected: (_) => ref
                                        .read(exploreFiltersProvider.notifier)
                                        .update(category: category.id),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: filters.sort,
                                  isExpanded: true,
                                  icon: const Icon(AppIcons.chevron, size: 15),
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11,
                                    color: AppColors.heading,
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'relevance',
                                      child: Text('Recommended'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'rating',
                                      child: Text('Highest rated'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'priceAsc',
                                      child: Text('Price: low to high'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'priceDesc',
                                      child: Text('Price: high to low'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'newest',
                                      child: Text('Newest'),
                                    ),
                                  ],
                                  onChanged: (value) => ref
                                      .read(exploreFiltersProvider.notifier)
                                      .update(sort: value),
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            OutlinedButton.icon(
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                useSafeArea: true,
                                builder: (_) => const _FiltersSheet(),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 7,
                                ),
                              ),
                              icon: const Icon(AppIcons.filter, size: 15),
                              label: const Text(
                                'Filters',
                                style: TextStyle(fontSize: 10),
                              ),
                            ),
                            const SizedBox(width: 7),
                            IconButton(
                              tooltip: _list ? 'Grid view' : 'List view',
                              onPressed: () => setState(() => _list = !_list),
                              icon: Icon(
                                _list ? AppIcons.grid : AppIcons.list,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 21),
                        const Text(
                          'YOUR CELEBRATION STARTS HERE',
                          style: TextStyle(
                            fontSize: 7,
                            letterSpacing: 1.1,
                            color: AppColors.eyebrow,
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            if (results.asData != null)
                              Text(
                                '${results.asData!.value.total} results',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                        if (filters.query.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text('Searching for “${filters.query}”.'),
                          ),
                      ],
                    ),
                  ),
                ),
                ...results.when(
                  loading: () => [
                    const SliverPadding(
                      padding: AppSpace.page,
                      sliver: SliverToBoxAdapter(
                        child: LoadingSkeleton(count: 2),
                      ),
                    ),
                  ],
                  error: (error, _) => [
                    SliverToBoxAdapter(
                      child: error is ApiExceptionForStaleSearch
                          ? const LoadingIndicator(
                              label: 'Searching the marketplace',
                            )
                          : ErrorState(
                              error: error,
                              onRetry: () => ref.invalidate(exploreProvider),
                            ),
                    ),
                  ],
                  data: (data) => data.rows.isEmpty
                      ? [
                          const SliverPadding(
                            padding: AppSpace.page,
                            sliver: SliverToBoxAdapter(
                              child: EmptyState(
                                title: 'Let’s try a different combination.',
                                message:
                                    'Try another category, location or search.',
                              ),
                            ),
                          ),
                        ]
                      : [
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal:
                                  MediaQuery.sizeOf(context).width * .06,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: ResponsiveCards(
                                minimumWidth: _list
                                    ? MediaQuery.sizeOf(context).width
                                    : 140,
                                children: [
                                  for (final item in data.rows)
                                    item.isVendor
                                        ? VendorCard(
                                            vendor: item,
                                            onTap: () =>
                                                openListing(context, item),
                                          )
                                        : item.isPackage
                                        ? PackageCard(
                                            listing: item,
                                            onTap: () =>
                                                openListing(context, item),
                                          )
                                        : ServiceCard(
                                            listing: item,
                                            onTap: () =>
                                                openListing(context, item),
                                          ),
                                ],
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: AppSpace.page,
                              child: Column(
                                children: [
                                  if (data.pageError != null)
                                    ErrorState(
                                      error: data.pageError!,
                                      onRetry: () => ref
                                          .read(exploreProvider.notifier)
                                          .loadMore(),
                                    )
                                  else if (data.hasMore)
                                    PrimaryButton(
                                      label: 'Load more',
                                      loading: data.loadingMore,
                                      onPressed: () => ref
                                          .read(exploreProvider.notifier)
                                          .loadMore(),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FiltersSheet extends ConsumerWidget {
  const _FiltersSheet();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(exploreFiltersProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        21,
        21,
        21,
        21 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Refine your search',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Close filters',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(AppIcons.close),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            children: [
              for (final type in const [
                ('services', 'Services'),
                ('vendors', 'Vendors'),
                ('packages', 'Packages'),
              ])
                ChoiceChip(
                  label: Text(type.$2),
                  selected: filters.type == type.$1,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontFamily: AppTypography.sans,
                    color: filters.type == type.$1
                        ? Colors.white
                        : AppColors.muted,
                    fontSize: 11,
                  ),
                  onSelected: (_) => ref
                      .read(exploreFiltersProvider.notifier)
                      .update(type: type.$1),
                ),
            ],
          ),
          const SizedBox(height: 14),
          FilterChip(
            label: const Text('4+ stars'),
            selected: filters.rating == 4,
            labelStyle: TextStyle(
              fontFamily: AppTypography.sans,
              color: filters.rating == 4 ? Colors.white : AppColors.muted,
              fontSize: 11,
            ),
            onSelected: (selected) => ref
                .read(exploreFiltersProvider.notifier)
                .update(rating: selected ? 4 : 0),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              TextButton(
                onPressed: () => ref
                    .read(exploreFiltersProvider.notifier)
                    .openType(filters.type),
                child: const Text('Reset filters'),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Apply filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
