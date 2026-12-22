import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../design_system/components/marrynest_header.dart';
import '../../features/marketplace/marketplace_ui.dart';
import '../../features/auth/auth_ui.dart';
import 'location_selector.dart';
import 'customer_cart_action.dart';
import 'app_navigation_drawer.dart';

class WebsiteHeader extends ConsumerWidget {
  const WebsiteHeader({
    super.key,
    this.transparent = false,
    this.showBack = false,
    this.backFallback = '/explore',
  });
  final bool transparent, showBack;
  final String backFallback;
  static double heightFor(WidgetRef ref) => 119;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authSessionProvider).asData?.value;
    return MarryNestHeader(
      transparent: transparent,
      location: LocationSelector(compact: true, anchorContext: context),
      cartAction: user?.role == 'Customer' ? const CustomerCartAction() : null,
      onHome: () => context.go('/home'),
      onBack: showBack
          ? () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(backFallback);
              }
            }
          : null,
      accountLabel: user == null ? 'Login' : 'My Account',
      showWishlist: user == null || user.role == 'Customer',
      onSearch: () => showDialog<void>(
        context: context,
        useSafeArea: true,
        builder: (_) => const _MarketplaceSearchDialog(),
      ),
      onAccount: () {
        if (user == null) {
          context.push('/auth/login');
        } else {
          context.go('/account');
        }
      },
      onWishlist: () => context.push('/wishlist'),
      onMenu: () => showAppNavigationDrawer(context),
    );
  }
}

class _MarketplaceSearchDialog extends ConsumerStatefulWidget {
  const _MarketplaceSearchDialog();
  @override
  ConsumerState<_MarketplaceSearchDialog> createState() =>
      _MarketplaceSearchDialogState();
}

class _MarketplaceSearchDialogState
    extends ConsumerState<_MarketplaceSearchDialog> {
  late final TextEditingController _search;
  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: ref.read(exploreFiltersProvider).query,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit() {
    if (_search.text.trim().isEmpty) return;
    ref.read(exploreProvider.notifier).search(_search.text);
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.go('/explore');
  }

  @override
  Widget build(BuildContext context) => Dialog(
    key: const ValueKey('marketplace-search-dialog'),
    alignment: Alignment.topCenter,
    insetPadding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: TextField(
      controller: _search,
      autofocus: true,
      maxLength: 200,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        counterText: '',
        hintText: 'Search venues, vendors…',
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        prefixIcon: IconButton(
          tooltip: 'Close search',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(AppIcons.back, size: 18),
        ),
        suffixIcon: IconButton(
          tooltip: 'Submit search',
          onPressed: _submit,
          icon: const Icon(AppIcons.search, size: 18),
        ),
      ),
    ),
  );
}
