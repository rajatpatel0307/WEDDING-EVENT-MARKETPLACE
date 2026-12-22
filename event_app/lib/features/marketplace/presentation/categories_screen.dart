import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../design_system/components/ui_components.dart';
import '../../../shared/widgets/website_header.dart';
import '../marketplace.dart';
import 'category_details.dart';
import 'marketplace_providers.dart';
import 'widgets/marketplace_cards.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});
  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  final _search = TextEditingController();
  String _group = 'All categories';

  void _reset() => setState(() {
    _search.clear();
    _group = 'All categories';
  });

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final categories =
        catalog.asData?.value.categories ?? const <MarketplaceCategory>[];
    final query = _search.text.trim().toLowerCase();
    final visible = categories.where((category) {
      final details = categoryDetails(category.name, category.description);
      return (_group == 'All categories' || details.group == _group) &&
          '${category.name} ${details.subtitle} ${category.description ?? ''}'
              .toLowerCase()
              .contains(query);
    }).toList();
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(WebsiteHeader.heightFor(ref)),
        child: const SafeArea(
          child: WebsiteHeader(showBack: true, backFallback: '/home'),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(catalogProvider);
            try {
              await ref.read(catalogProvider.future);
            } catch (_) {
              /* Render the error below. */
            }
          },
          child: SingleChildScrollView(
            key: const PageStorageKey('categories-scroll'),
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1360),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Find your celebration essentials',
                      style: AppTypography.display.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Big moments. Little details. Everything in between.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      key: const ValueKey('category-search'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Search categories',
                        hintText: 'What are you looking for?',
                        prefixIcon: const Icon(AppIcons.search, size: 18),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear category search',
                                icon: const Icon(AppIcons.close, size: 16),
                                onPressed: () => setState(_search.clear),
                              ),
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(28)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final group in [
                            'All categories',
                            ...categoryGroups,
                          ])
                            if (group == 'All categories' ||
                                categories.any(
                                  (c) =>
                                      categoryDetails(
                                        c.name,
                                        c.description,
                                      ).group ==
                                      group,
                                ))
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  key: ValueKey('category-group-$group'),
                                  selected: _group == group,
                                  showCheckmark: false,
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: _group == group
                                        ? Colors.white
                                        : AppColors.muted,
                                    fontSize: 12,
                                  ),
                                  avatar: Icon(
                                    group == 'All categories'
                                        ? AppIcons.grid
                                        : categoryDetails(
                                            categories
                                                .firstWhere(
                                                  (c) =>
                                                      categoryDetails(
                                                        c.name,
                                                        c.description,
                                                      ).group ==
                                                      group,
                                                )
                                                .name,
                                            null,
                                          ).icon,
                                    size: 15,
                                    color: _group == group
                                        ? Colors.white
                                        : AppColors.muted,
                                  ),
                                  label: Text(
                                    '$group  ${group == 'All categories' ? categories.length : categories.where((c) => categoryDetails(c.name, c.description).group == group).length}',
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _group = group),
                                ),
                              ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: AppColors.border),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              catalog.isLoading && categories.isEmpty
                                  ? 'Loading categories...'
                                  : 'Showing ${visible.length} of ${categories.length} categories',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        if (_search.text.isNotEmpty ||
                            _group != 'All categories')
                          TextButton(
                            onPressed: _reset,
                            child: const Text('Clear filters'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (visible.isNotEmpty)
                      LayoutBuilder(
                        builder: (context, bounds) {
                          final scaled =
                              MediaQuery.textScalerOf(context).scale(12) > 19;
                          final columns = scaled
                              ? 1
                              : bounds.maxWidth >= 1100
                              ? 4
                              : bounds.maxWidth >= 720
                              ? 3
                              : 2;
                          final spacing = bounds.maxWidth < 448 ? 12.0 : 20.0;
                          final width =
                              (bounds.maxWidth - spacing * (columns - 1)) /
                              columns;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final category in visible)
                                SizedBox(
                                  width: width,
                                  child: _CategoryDirectoryCard(
                                    key: ValueKey(
                                      'directory-category-${category.id}',
                                    ),
                                    category: category,
                                    compact: width < 220,
                                    onTap: () {
                                      ref
                                          .read(exploreFiltersProvider.notifier)
                                          .openCategory(
                                            category.id,
                                            type: 'vendors',
                                          );
                                      context.go('/explore');
                                    },
                                  ),
                                ),
                            ],
                          );
                        },
                      )
                    else if (categories.isNotEmpty)
                      EmptyState(
                        title: 'No categories found',
                        message: 'Try a different search or clear your filters to explore the full collection.',
                        action: TextButton(
                          onPressed: _reset,
                          child: const Text('View all categories'),
                        ),
                      )
                    else if (catalog.isLoading)
                      const LoadingSkeleton(count: 2)
                    else if (catalog.hasError)
                      ErrorState(
                        error: catalog.error!,
                        onRetry: () => ref.invalidate(catalogProvider),
                      )
                    else
                      const EmptyState(
                        title: 'Our category collection is growing.',
                        message: 'Check back for more celebration essentials.',
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryDirectoryCard extends StatelessWidget {
  const _CategoryDirectoryCard({
    super.key,
    required this.category,
    required this.onTap,
    this.compact = false,
  });
  final MarketplaceCategory category;
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final details = categoryDetails(category.name, category.description);
    return Material(
      color: AppColors.warmSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compact ? 6 : 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: AspectRatio(
                  aspectRatio: compact ? 1.2 : 1.35,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MarketplaceNetworkImage(
                        url: category.image,
                        cloudinaryOnly: true,
                      ),
                      Positioned(
                        left: compact ? 8 : 12,
                        top: compact ? 8 : 12,
                        right: compact ? 8 : 12,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 8 : 10,
                              vertical: compact ? 5 : 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xF2FFFAF4),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Text(
                              details.group,
                              style: TextStyle(
                                fontSize: compact ? 9 : 10,
                                color: Color(0xFF765D53),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: compact ? 8 : 12,
                        bottom: compact ? 8 : 12,
                        child: CircleAvatar(
                          radius: compact ? 14 : 18,
                          backgroundColor: const Color(0xF2FFFAF4),
                          child: Icon(
                            details.icon,
                            size: compact ? 16 : 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: compact
                    ? const EdgeInsets.fromLTRB(8, 12, 8, 8)
                    : const EdgeInsets.fromLTRB(12, 16, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.textScalerOf(context)
                            .scale(compact ? 66 : 50),
                      ),
                      child: Text(
                        category.name,
                        maxLines: compact ? 3 : null,
                        overflow: compact
                            ? TextOverflow.ellipsis
                            : TextOverflow.clip,
                        style: AppTypography.display.copyWith(
                          fontSize: compact ? 17 : 20,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.textScalerOf(context)
                            .scale(compact ? 50 : 40),
                      ),
                      child: Text(
                        details.subtitle,
                        maxLines: compact ? 3 : null,
                        overflow: compact
                            ? TextOverflow.ellipsis
                            : TextOverflow.clip,
                        style: TextStyle(
                          fontSize: compact ? 11 : 12,
                          height: compact ? 1.5 : 1.7,
                          color: Color(0xFF95827B),
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 8 : 16),
                    const Divider(color: AppColors.rule),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          compact ? 'Explore' : 'Explore category',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                        const CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.blush,
                          child: Icon(
                            AppIcons.arrow,
                            size: 15,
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
}
