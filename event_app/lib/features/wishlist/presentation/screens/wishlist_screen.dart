import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/workspace_widgets.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../customer_workspace/customer_workspace_ui.dart';
import '../../../marketplace/marketplace.dart';
import '../../../marketplace/marketplace_ui.dart';
import '../widgets/wishlist_card.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WorkspaceScaffold(
    title: 'Wishlist',
    commerce: true,
    child: RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(customerWishlistProvider);
        await settleWorkspaceRefresh(ref.read(customerWishlistProvider.future));
      },
      child: ListView(
        padding: EdgeInsets.all(
          ref.watch(customerWishlistProvider).asData?.value.isNotEmpty == true
              ? 12
              : 21,
        ),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const WorkspaceHeading('Saved with love'),
          WorkspaceAsync(
            value: ref.watch(customerWishlistProvider),
            retry: () => ref.invalidate(customerWishlistProvider),
            builder: (items) => items.isEmpty
                ? EmptyState(
                    title: 'Your saved inspiration',
                    message: 'Save the people and possibilities you love.',
                    action: TextButton(
                      onPressed: () => context.go('/explore'),
                      child: const Text('Explore services'),
                    ),
                  )
                : _WishlistRows(items: items),
          ),
        ],
      ),
    ),
  );
}

class _WishlistRows extends StatelessWidget {
  const _WishlistRows({required this.items});
  final List<MarketplaceListing> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final largeText = MediaQuery.textScalerOf(context).scale(12) > 19;
      final columns = largeText
          ? 1
          : bounds.maxWidth >= 1080
          ? 4
          : bounds.maxWidth >= 700
          ? 3
          : 2;
      return Column(
        children: [
          for (var start = 0; start < items.length; start += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var offset = 0; offset < columns; offset++) ...[
                      if (offset > 0) const SizedBox(width: 10),
                      Expanded(
                        child: start + offset >= items.length
                            ? const SizedBox.shrink()
                            : _SavedWishlistCard(item: items[start + offset]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _SavedWishlistCard extends ConsumerWidget {
  const _SavedWishlistCard({required this.item});
  final MarketplaceListing item;

  void _open(BuildContext context) {
    final target = item.isVendor
        ? item.vendorId ?? item.savedTargetId
        : item.isPackage
        ? item.savedTargetId
        : item.serviceId ?? item.savedTargetId;
    if (target == null) return;
    context.push(
      '${item.isVendor
          ? '/vendors/'
          : item.isPackage
          ? '/packages/'
          : '/services/'}${Uri.encodeComponent(target)}',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mutation = ref.watch(customerMutationProvider('wishlist:${item.id}'));
    final vendorId = item.vendorId ?? item.savedTargetId;
    return WishlistCard(
      key: ValueKey('wishlist-card-${item.id}'),
      item: item,
      error: mutation.error,
      onOpen: item.available ? () => _open(context) : null,
      onExplore: item.available && item.isVendor && vendorId != null
          ? () {
              ref
                  .read(exploreFiltersProvider.notifier)
                  .openVendor(vendorId, item.name);
              context.go('/explore');
            }
          : null,
      onRemove: mutation.busy || mutation.unknown
          ? null
          : () async {
              final result = await ref
                  .read(
                    customerMutationProvider('wishlist:${item.id}').notifier,
                  )
                  .submit(
                    (repo) =>
                        repo.saveWishlist(item.id, item.type, remove: true),
                  );
              if (result != null && context.mounted) {
                ref.invalidate(customerWishlistProvider);
              }
            },
    );
  }
}
