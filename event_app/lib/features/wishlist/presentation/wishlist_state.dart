import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../customer_workspace/customer_workspace_ui.dart';
import '../../marketplace/marketplace.dart';

typedef WishlistTarget = ({String id, String type});

String wishlistOperation(WishlistTarget target) =>
    'wishlist-toggle:${target.type}:${target.id}';

MarketplaceListing? findSavedWishlistItem(
  Iterable<MarketplaceListing> items,
  WishlistTarget target,
) => items.where((item) {
  final type = item.isVendor
      ? 'Vendor'
      : item.isPackage
      ? 'Package'
      : 'Service';
  final id = item.isVendor
      ? item.vendorId ?? item.savedTargetId ?? item.id
      : item.isPackage
      ? item.savedTargetId ?? item.id
      : item.serviceId ?? item.savedTargetId ?? item.id;
  return type == target.type && id == target.id;
}).firstOrNull;

final savedMarketplaceItemProvider = Provider.autoDispose
    .family<MarketplaceListing?, WishlistTarget>((ref, target) {
      if (ref.watch(customerIdentityProvider) == null) return null;
      final items = ref.watch(customerWishlistProvider).asData?.value;
      return items == null ? null : findSavedWishlistItem(items, target);
    });
