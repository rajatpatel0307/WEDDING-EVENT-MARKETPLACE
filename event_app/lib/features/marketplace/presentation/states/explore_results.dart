import '../../marketplace.dart';

class ExploreResults {
  const ExploreResults({
    required this.rows,
    required this.total,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.pageError,
  });
  final List<MarketplaceListing> rows;
  final int total, page;
  final bool hasMore, loadingMore;
  final Object? pageError;
}
