import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design_system/components/wishlist_button.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../save_marketplace_item.dart';
import '../wishlist_state.dart';

class MarketplaceWishlistButton extends ConsumerWidget {
  const MarketplaceWishlistButton({
    super.key,
    required this.id,
    required this.type,
  });
  final String id, type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = (id: id, type: type);
    final saved = ref.watch(savedMarketplaceItemProvider(target));
    final mutation = ref.watch(
      customerMutationProvider(wishlistOperation(target)),
    );
    return WishlistButton(
      selected: saved != null,
      onPressed: mutation.busy || mutation.unknown
          ? null
          : () => saveMarketplaceItem(context, ref, id, type),
    );
  }
}
