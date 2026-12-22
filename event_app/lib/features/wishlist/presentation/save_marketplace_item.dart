import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/workspace_widgets.dart';
import '../../../core/errors/customer_failure.dart';
import '../../../design_system/components/ui_components.dart';
import '../../auth/auth_ui.dart';
import '../../customer_workspace/customer_workspace_ui.dart';
import 'wishlist_state.dart';

Future<void> saveMarketplaceItem(
  BuildContext context,
  WidgetRef ref,
  String id,
  String type,
) async {
  final user = ref.read(authSessionProvider).asData?.value;
  if (user == null) {
    context.push(
      Uri(
        path: '/auth/login',
        queryParameters: {
          'redirect': type == 'Vendor'
              ? '/vendors/$id'
              : type == 'Package'
              ? '/packages/$id'
              : '/services/$id',
        },
      ).toString(),
    );
    return;
  }
  if (user.role != 'Customer') {
    showAppSnackbar(
      context,
      'Use a customer account to save marketplace items.',
    );
    return;
  }
  final target = (id: id, type: type);
  final operation = wishlistOperation(target);
  final mutation = ref.read(customerMutationProvider(operation));
  if (mutation.busy || mutation.unknown) return;
  final result = await ref
      .read(customerMutationProvider(operation).notifier)
      .submit((repo) async {
        final items = await ref.read(customerWishlistProvider.future);
        if (!context.mounted || ref.read(customerIdentityProvider) != user.id) {
          throw const CustomerFailure(
            'Your account changed. Please try again.',
          );
        }
        final saved = findSavedWishlistItem(items, target);
        return repo.saveWishlist(saved?.id ?? id, type, remove: saved != null);
      });
  if (!context.mounted || ref.read(customerIdentityProvider) != user.id) return;
  ref.invalidate(customerWishlistProvider);
  showAppSnackbar(
    context,
    result?.message ??
        workspaceError(ref.read(customerMutationProvider(operation)).error),
  );
}
