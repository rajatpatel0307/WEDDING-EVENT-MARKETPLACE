import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../marketplace.dart';
import '../marketplace_providers.dart';

const exploreSortOptions = <String, String>{
  'relevance': 'Recommended',
  'rating': 'Highest rated',
  'priceAsc': 'Price: low to high',
  'priceDesc': 'Price: high to low',
  'newest': 'Newest',
};

class ExploreControls extends ConsumerWidget {
  const ExploreControls({
    super.key,
    required this.list,
    required this.onToggleView,
  });
  final bool list;
  final VoidCallback onToggleView;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(exploreFiltersProvider);
    final controller = ref.read(exploreFiltersProvider.notifier);
    final categories =
        ref.watch(catalogProvider).asData?.value.categories ??
        const <MarketplaceCategory>[];
    final selected = categories
        .where((c) => c.id == filters.category)
        .firstOrNull;
    final active = [
      filters.category.isNotEmpty,
      filters.rating > 0,
      filters.query.isNotEmpty,
      filters.vendor.isNotEmpty,
    ].where((value) => value).length;
    final count = ref.watch(exploreProvider).asData?.value.total;
    final title =
        selected?.name ??
        switch (filters.type) {
          'vendors' => 'Meet your dream team',
          'packages' => 'Made for your celebration',
          _ => 'Discover the possibilities',
        };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppTypography.serif,
            fontFamilyFallback: ['Gelasio'],
            fontSize: 27,
            height: 1.15,
            letterSpacing: -.6,
            color: AppColors.heading,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          key: const PageStorageKey('explore-category-tabs'),
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final category in [
                const MarketplaceCategory(id: '', name: 'All categories'),
                ...categories,
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category.name),
                    selected: filters.category == category.id,
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: filters.category == category.id
                          ? AppColors.surface
                          : AppColors.muted,
                    ),
                    onSelected: (_) => controller.update(category: category.id),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  child: Row(
                    children: [
                      const Icon(
                        AppIcons.sort,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            key: const ValueKey('explore-sort'),
                            value: filters.sort,
                            isExpanded: true,
                            icon: const Icon(AppIcons.chevron, size: 14),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11,
                              color: AppColors.heading,
                            ),
                            items: [
                              for (final entry in exploreSortOptions.entries)
                                DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(
                                    entry.value,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) =>
                                controller.update(sort: value),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => showExploreFilters(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 11),
                backgroundColor: active > 0
                    ? AppColors.blush
                    : AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              icon: const Icon(AppIcons.filter, size: 16),
              label: Text(
                active > 0 ? 'Filters ($active)' : 'Filters',
                style: const TextStyle(fontSize: 11),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: list ? 'Grid view' : 'List view',
              onPressed: onToggleView,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              icon: Icon(list ? AppIcons.grid : AppIcons.list, size: 18),
            ),
          ],
        ),
        if (active > 0) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 4,
            children: [
              if (filters.vendor.isNotEmpty)
                InputChip(
                  label: Text(
                    'Services by ${filters.vendorName.isEmpty ? 'this vendor' : filters.vendorName}',
                  ),
                  onDeleted: () => controller.apply(
                    filters.copyWith(vendor: '', vendorName: ''),
                  ),
                ),
              if (filters.query.isNotEmpty)
                InputChip(
                  label: Text('Search: ${filters.query}'),
                  onDeleted: () {
                    controller.apply(filters.copyWith(query: ''));
                  },
                ),
              if (filters.rating > 0)
                InputChip(
                  label: Text('${filters.rating}+ stars'),
                  onDeleted: () => controller.update(rating: 0),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                filters.query.isEmpty
                    ? 'Explore ${filters.type}'
                    : 'Search results',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.heading,
                ),
              ),
            ),
            if (count != null)
              Text(
                '$count ${count == 1 ? 'result' : 'results'}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
          ],
        ),
      ],
    );
  }
}

Future<void> showExploreFilters(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _FiltersSheet(),
    );

class _FiltersSheet extends ConsumerStatefulWidget {
  const _FiltersSheet();
  @override
  ConsumerState<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<_FiltersSheet> {
  late ExploreFilters _draft;
  @override
  void initState() {
    super.initState();
    _draft = ref.read(exploreFiltersProvider);
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(catalogProvider).asData?.value.categories ??
        const <MarketplaceCategory>[];
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .82,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Refine your search',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: AppColors.heading,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close filters',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(AppIcons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Find the right fit for your celebration.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      const _FilterLabel('Browse'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final type in const [
                            ('services', 'Services'),
                            ('vendors', 'Vendors'),
                            ('packages', 'Packages'),
                          ])
                            ChoiceChip(
                              label: Text(type.$2),
                              selected: _draft.type == type.$1,
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 12,
                                color: _draft.type == type.$1
                                    ? AppColors.surface
                                    : AppColors.muted,
                              ),
                              onSelected: (_) => setState(
                                () => _draft = _draft.copyWith(type: type.$1),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const _FilterLabel('Category'),
                      DropdownButtonFormField<String>(
                        key: ValueKey('filter-category-${_draft.category}'),
                        initialValue:
                            categories.any((c) => c.id == _draft.category)
                            ? _draft.category
                            : '',
                        isExpanded: true,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12,
                          color: AppColors.heading,
                        ),
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 16,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('All categories'),
                          ),
                          for (final c in categories)
                            DropdownMenuItem(
                              value: c.id,
                              child: Text(
                                c.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(
                          () => _draft = _draft.copyWith(category: value),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _FilterLabel('Customer rating'),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilterChip(
                          avatar: Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: _draft.rating == 4
                                ? AppColors.surface
                                : AppColors.rating,
                          ),
                          label: const Text('4+ stars'),
                          selected: _draft.rating == 4,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            color: _draft.rating == 4
                                ? AppColors.surface
                                : AppColors.muted,
                          ),
                          onSelected: (selected) => setState(
                            () => _draft = _draft.copyWith(
                              rating: selected ? 4 : 0,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              const Divider(color: AppColors.rule),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, bounds) {
                  final reset = TextButton(
                    onPressed: () => setState(
                      () => _draft = ExploreFilters(type: _draft.type),
                    ),
                    child: const Text('Reset filters'),
                  );
                  final apply = FilledButton(
                    onPressed: () {
                      ref.read(exploreFiltersProvider.notifier).apply(_draft);
                      Navigator.pop(context);
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Apply filters'),
                  );
                  if (MediaQuery.textScalerOf(context).scale(12) > 18) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [reset, apply],
                    );
                  }
                  return Row(
                    children: [
                      reset,
                      const SizedBox(width: 18),
                      Expanded(child: apply),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterLabel extends StatelessWidget {
  const _FilterLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.heading,
      ),
    ),
  );
}
