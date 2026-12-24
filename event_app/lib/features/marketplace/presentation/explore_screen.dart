import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/website_header.dart';
import '../../../design_system/components/ui_components.dart';
import '../marketplace.dart';
import 'listing_navigation.dart';
import 'marketplace_providers.dart';
import 'widgets/explore_controls.dart';
import 'widgets/explore_listing_card.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key, this.showBack = false, this.initialFilters});
  final bool showBack;
  final ExploreFilters? initialFilters;
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  bool _list = false;
  late bool _ready;

  @override
  void initState() {
    super.initState();
    _ready = widget.initialFilters == null;
    if (!_ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(exploreFiltersProvider.notifier).apply(widget.initialFilters!);
        setState(() => _ready = true);
      });
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(exploreProvider);
    try {
      await ref.read(exploreProvider.future);
    } catch (_) {
      /* The results state renders the error. */
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: SafeArea(child: LoadingIndicator(label: 'Finding services')),
      );
    }
    final results = ref.watch(exploreProvider);
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(WebsiteHeader.heightFor(ref)),
        child: SafeArea(
          child: WebsiteHeader(
            showBack: widget.showBack,
            backFallback: '/home',
          ),
        ),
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
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  sliver: SliverToBoxAdapter(
                    child: ExploreControls(
                      list: _list,
                      onToggleView: () => setState(() => _list = !_list),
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
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 28,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                children: [
                                  const EmptyState(
                                    title: 'Find a different possibility',
                                    message: 'Try another category, rating or search.',
                                  ),
                                  TextButton.icon(
                                    onPressed: () => ref
                                        .read(exploreFiltersProvider.notifier)
                                        .openType(
                                          ref.read(exploreFiltersProvider).type,
                                        ),
                                    icon: const Icon(
                                      AppIcons.refresh,
                                      size: 16,
                                    ),
                                    label: const Text('Reset filters'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ]
                      : [
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverLayoutBuilder(
                              builder: (context, constraints) {
                                final enlarged =
                                    MediaQuery.textScalerOf(context).scale(12) >
                                    18;
                                final columns = _list || enlarged
                                    ? 1
                                    : ((constraints.crossAxisExtent + 12) / 148)
                                          .floor()
                                          .clamp(1, 4);
                                return SliverList.builder(
                                  itemCount: (data.rows.length / columns)
                                      .ceil(),
                                  itemBuilder: (context, row) => Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (
                                            var column = 0;
                                            column < columns;
                                            column++
                                          ) ...[
                                            if (column > 0)
                                              const SizedBox(width: 12),
                                            Expanded(
                                              child:
                                                  row * columns + column >=
                                                      data.rows.length
                                                  ? const SizedBox.shrink()
                                                  : _card(
                                                      context,
                                                      data.rows[row * columns +
                                                          column],
                                                    ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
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
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, MarketplaceListing item) =>
      ExploreListingCard(
        key: ValueKey('explore-card-${item.type}-${item.id}'),
        listing: item,
        horizontal: _list,
        onTap: () => openListing(context, item),
      );
}
