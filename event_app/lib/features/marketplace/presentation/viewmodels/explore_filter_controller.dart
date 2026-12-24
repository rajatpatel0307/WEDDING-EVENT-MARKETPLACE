import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../states/explore_filters.dart';

class ExploreFilterController extends Notifier<ExploreFilters> {
  Timer? _timer;
  @override
  ExploreFilters build() {
    ref.onDispose(() => _timer?.cancel());
    return const ExploreFilters();
  }

  void search(String text) {
    _timer?.cancel();
    _timer = Timer(
      const Duration(milliseconds: 400),
      () => state = state.copyWith(query: text.trim()),
    );
  }

  void update({String? category, String? type, String? sort, int? rating}) {
    state = state.copyWith(
      category: category,
      type: type,
      sort: sort,
      rating: rating,
    );
  }

  void apply(ExploreFilters filters) {
    _timer?.cancel();
    state = filters;
  }

  void openCategory(String category, {String type = 'services'}) {
    _timer?.cancel();
    state = ExploreFilters(category: category, type: type);
  }

  void openType(String type) {
    _timer?.cancel();
    state = ExploreFilters(type: type);
  }

  void openVendor(String id, String name) {
    _timer?.cancel();
    state = ExploreFilters(vendor: id, vendorName: name);
  }
}

final exploreFiltersProvider =
    NotifierProvider<ExploreFilterController, ExploreFilters>(
      ExploreFilterController.new,
    );
