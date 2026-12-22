import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../marketplace.dart';

RequestCancellation requestToken(Ref ref) {
  final token = RequestCancellation();
  ref.onDispose(() => token.cancel('Provider disposed'));
  return token;
}

final catalogProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(marketplaceRepositoryProvider).catalog(requestToken(ref)),
);
final locationsProvider = FutureProvider.autoDispose(
  (ref) =>
      ref.watch(marketplaceRepositoryProvider).locations(requestToken(ref)),
);
final serviceDetailsProvider = FutureProvider.autoDispose
    .family<ServiceDetails, String>(
      (ref, id) => ref
          .watch(marketplaceRepositoryProvider)
          .service(id, requestToken(ref)),
    );
final vendorDetailsProvider = FutureProvider.autoDispose
    .family<VendorDetails, String>(
      (ref, id) => ref
          .watch(marketplaceRepositoryProvider)
          .vendor(id, requestToken(ref)),
    );
final vendorReviewsProvider = FutureProvider.autoDispose
    .family<VendorReviews, String>(
      (ref, id) => ref
          .watch(marketplaceRepositoryProvider)
          .vendorReviews(id, requestToken(ref)),
    );
final packageServiceProvider = FutureProvider.autoDispose
    .family<String, String>(
      (ref, id) => ref
          .watch(marketplaceRepositoryProvider)
          .packageService(id, requestToken(ref)),
    );
final availabilityProvider = FutureProvider.autoDispose
    .family<List<AvailabilityDay>, ({String id, String from})>(
      (ref, key) => ref
          .watch(marketplaceRepositoryProvider)
          .availability(key.id, key.from, requestToken(ref)),
    );
