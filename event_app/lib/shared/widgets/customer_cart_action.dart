import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../features/auth/auth_ui.dart';
import '../../features/customer_workspace/customer_workspace_ui.dart';

class CustomerCartAction extends ConsumerWidget {
  const CustomerCartAction({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authSessionProvider).asData?.value?.role != 'Customer') {
      return const SizedBox.shrink();
    }
    final count = ref.watch(customerCartProvider).asData?.value.count;
    return IconButton(
      tooltip: count == null ? 'My Cart' : 'My Cart, $count items',
      onPressed: () => context.push('/cart'),
      style: compact
          ? IconButton.styleFrom(
              minimumSize: const Size(44, 44),
              maximumSize: const Size(60, 44),
              padding: EdgeInsets.zero,
            )
          : null,
      icon: SizedBox.square(
        dimension: 26,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 2,
              bottom: 1,
              child: Icon(AppIcons.shoppingCart, size: compact ? 18 : 20),
            ),
            if (count != null && count > 0)
              Positioned(
                top: 0,
                right: -2,
                child: ExcludeSemantics(
                  child: Container(
                    width: count > 99
                        ? 24
                        : count > 9
                        ? 20
                        : 16,
                    height: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      border: Border.all(color: AppColors.surface),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          count > 99 ? '99+' : '$count',
                          style: const TextStyle(
                            fontSize: 10,
                            height: 1,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
