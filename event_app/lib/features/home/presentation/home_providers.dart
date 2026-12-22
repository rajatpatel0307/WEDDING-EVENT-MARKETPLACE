import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../marketplace/marketplace_ui.dart';
import '../../marketplace/marketplace.dart';

final heroVideoEnabledProvider = Provider<bool>((ref) => true);
final homeCategoryMotionEnabledProvider = Provider<bool>((ref) => true);

class HomeVendorCategory extends Notifier<String> {
  @override
  String build() => '';
  void select(String value) => state = value;
}

final homeVendorCategoryProvider = NotifierProvider<HomeVendorCategory, String>(
  HomeVendorCategory.new,
);
final homeFilteredVendorsProvider =
    FutureProvider.autoDispose<List<MarketplaceListing>>((ref) async {
      final category = ref.watch(homeVendorCategoryProvider);
      if (category.isEmpty) {
        return (await ref.watch(homeCollectionsProvider.future)).vendors;
      }
      return (await ref.watch(marketplaceRepositoryProvider).discover({
        'type': 'vendors',
        'category': category,
        'city': ref.watch(selectedLocationProvider)?.id ?? '',
        'pageSize': 20,
      }, requestToken(ref))).rows;
    });

final homeCollectionsProvider = FutureProvider.autoDispose(
  (ref) => ref
      .watch(homeRepositoryProvider)
      .collections(
        ref.watch(selectedLocationProvider)?.id ?? '',
        requestToken(ref),
      ),
);
final homeServicesProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(marketplaceRepositoryProvider).discover({
    'type': 'services',
    'sort': 'rating',
    'pageSize': 4,
    'city': ref.watch(selectedLocationProvider)?.id ?? '',
  }, requestToken(ref)),
);
