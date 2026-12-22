import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../marketplace.dart';
import '../providers/marketplace_query_providers.dart';
import '../providers/location_provider.dart';
import '../states/explore_results.dart';
import 'explore_filter_controller.dart';

class ExploreViewModel extends AsyncNotifier<ExploreResults> {
  RequestCancellation? _active;
  int _generation = 0;
  void search(String text) {
    cancelPending();
    ref.read(exploreFiltersProvider.notifier).search(text);
  }

  void cancelPending() {
    _generation++;
    _active?.cancel('Search changed');
  }

  @override
  Future<ExploreResults> build() async {
    final filters = ref.watch(exploreFiltersProvider);
    final location = ref.watch(selectedLocationProvider);
    final repository = ref.watch(marketplaceRepositoryProvider);
    final token = _active = requestToken(ref);
    ref.onDispose(() => _active?.cancel('Explore disposed'));
    final generation = ++_generation;
    final DiscoveryPage page;
    try {
      page = await repository.discover(
        filters.toQuery(city: location?.id ?? ''),
        token,
      );
    } catch (_) {
      if (generation != _generation) throw const ApiExceptionForStaleSearch();
      rethrow;
    }
    if (generation != _generation) throw const ApiExceptionForStaleSearch();
    return ExploreResults(
      rows: List.unmodifiable(page.rows),
      total: page.total,
      page: page.page,
      hasMore: page.hasMore,
    );
  }

  Future<void> loadMore() async {
    final previous = state.asData?.value;
    if (previous == null || previous.loadingMore || !previous.hasMore) return;
    final generation = _generation;
    final token = _active = RequestCancellation();
    final filters = ref.read(exploreFiltersProvider);
    final city = ref.read(selectedLocationProvider)?.id ?? '';
    state = AsyncData(
      ExploreResults(
        rows: previous.rows,
        total: previous.total,
        page: previous.page,
        hasMore: previous.hasMore,
        loadingMore: true,
      ),
    );
    try {
      final page = await ref
          .read(marketplaceRepositoryProvider)
          .discover(
            filters.toQuery(city: city, page: previous.page + 1),
            token,
          );
      if (!ref.mounted || generation != _generation) return;
      final unique = {
        for (final row in [...previous.rows, ...page.rows]) row.id: row,
      };
      state = AsyncData(
        ExploreResults(
          rows: List.unmodifiable(unique.values),
          total: page.total,
          page: page.page,
          hasMore: page.hasMore,
        ),
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(
        ExploreResults(
          rows: previous.rows,
          total: previous.total,
          page: previous.page,
          hasMore: previous.hasMore,
          pageError: error,
        ),
      );
    }
  }
}

class ApiExceptionForStaleSearch implements Exception {
  const ApiExceptionForStaleSearch();
}

final exploreProvider = AsyncNotifierProvider<ExploreViewModel, ExploreResults>(
  ExploreViewModel.new,
);
