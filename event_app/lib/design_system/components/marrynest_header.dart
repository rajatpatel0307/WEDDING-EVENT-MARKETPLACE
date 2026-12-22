import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Website utility strip and mobile navbar; actions are supplied by the app.
class MarryNestHeader extends StatelessWidget {
  const MarryNestHeader({
    super.key,
    required this.location,
    this.onMenu,
    this.onSearch,
    required this.onWishlist,
    this.onAccount,
    this.transparent = false,
    this.onNotifications,
    this.onBack,
    this.onHome,
    this.accountLabel = 'Login',
    this.showWishlist = true,
    this.cartAction,
  });
  final Widget location;
  final VoidCallback? onMenu, onSearch, onAccount, onNotifications;
  final VoidCallback onWishlist;
  final VoidCallback? onBack, onHome;
  final String accountLabel;
  final bool showWishlist;
  final bool transparent;
  final Widget? cartAction;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        constraints: const BoxConstraints(minHeight: 44),
        width: double.infinity,
        color: transparent ? Colors.transparent : AppColors.blush,
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width * .04,
        ),
        alignment: Alignment.centerLeft,
        child: location,
      ),
      Container(
        height: 75,
        color: transparent ? Colors.transparent : AppColors.warmSurface,
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width * .04,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: onBack == null ? 'Open navigation' : 'Back',
              onPressed: onBack ?? onMenu,
              icon: Icon(
                onBack == null ? AppIcons.menu : AppIcons.back,
                size: 22,
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: 'MarryNest home',
                  child: InkWell(
                    onTap: onHome,
                    child: Image.asset(
                      AppAssets.logo,
                      width: 114,
                      height: 49,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Open search',
              onPressed: onSearch,
              icon: const Icon(AppIcons.search),
            ),
            if (showWishlist)
              IconButton(
                tooltip: 'Wishlist',
                onPressed: onWishlist,
                icon: const Icon(AppIcons.heart),
              ),
            ?cartAction,
            IconButton(
              tooltip: accountLabel,
              onPressed: onAccount,
              icon: const Icon(AppIcons.user),
            ),
          ],
        ),
      ),
    ],
  );
}
