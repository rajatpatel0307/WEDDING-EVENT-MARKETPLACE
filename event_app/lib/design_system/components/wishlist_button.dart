import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The caller controls authorization and persistence; this is visual only.
class WishlistButton extends StatelessWidget {
  const WishlistButton({
    super.key,
    required this.onPressed,
    this.selected = false,
  });
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    tooltip: selected ? 'Remove from wishlist' : 'Save to wishlist',
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.primary,
    ),
    icon: Icon(
      selected ? Icons.favorite : AppIcons.heart,
      color: AppColors.primary,
    ),
  );
}
