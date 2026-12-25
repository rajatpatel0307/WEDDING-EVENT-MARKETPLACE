import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_ui.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/password_screens.dart';
import '../../features/auth/presentation/screens/legal_screen.dart';
import '../../features/auth/presentation/screens/account_screen.dart';
import '../../features/auth/presentation/screens/admin_access_screen.dart';
import '../../features/auth/presentation/screens/edit_profile_screen.dart';
import '../../features/auth/presentation/feature_access_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/marketplace/presentation/explore_screen.dart';
import '../../features/marketplace/marketplace_ui.dart' show ExploreFilters;
import '../../features/marketplace/presentation/categories_screen.dart';
import '../../features/services/presentation/service_details_screen.dart';
import '../../features/vendors/presentation/vendor_details_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../shared/providers/bootstrap_provider.dart';
import '../../design_system/components/ui_components.dart';
import 'route_guards.dart';
import 'vendor_routes.dart';
import '../../features/payments/presentation/payment_screens.dart';
import '../../features/chat/presentation/chat_screens.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/customer_workspace/presentation/screens/customer_dashboard_screen.dart';
import '../../features/events/presentation/screens/events_screen.dart';
import '../../features/events/presentation/screens/event_form_screen.dart';
import '../../features/events/presentation/screens/event_details_screen.dart';
import '../../features/events/presentation/screens/event_location_screen.dart';
import '../../features/bookings/presentation/screens/bookings_screen.dart';
import '../../features/bookings/presentation/screens/booking_form_screen.dart';
import '../../features/bookings/presentation/screens/booking_details_screen.dart';
import '../../features/bookings/presentation/screens/booking_change_screen.dart';
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/checkout/presentation/screens/product_checkout_screen.dart';
import '../../features/addresses/presentation/screens/addresses_screen.dart';
import '../../features/addresses/presentation/screens/address_form_screen.dart';
import '../../features/orders/presentation/screens/orders_screen.dart';
import '../../features/orders/presentation/screens/order_details_screen.dart';
import '../../features/wishlist/presentation/screens/wishlist_screen.dart';
export 'route_guards.dart';

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(bootstrapProvider, (_, _) => refresh.refresh());
  ref.listen(authSessionProvider, (_, _) => refresh.refresh());
  ref.listen(authFlowProvider, (_, _) => refresh.refresh());
  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final startup = ref.read(bootstrapProvider),
          session = ref.read(authSessionProvider);
      final path = state.uri.path;
      final next = safeDestination(
        state.uri.queryParameters['redirect'] ??
            state.uri.queryParameters['next'],
      );
      if (startup.isLoading || startup.hasError || session.isLoading) {
        return path == '/splash'
            ? null
            : Uri(
                path: '/splash',
                queryParameters: {
                  'next': safeDestination(state.uri.toString()),
                },
              ).toString();
      }
      if (path == '/splash' || path == '/onboarding') return next;
      final user = session.asData?.value;
      if (user?.role == 'Admin') return path == '/admin' ? null : '/admin';
      if (path == '/admin') return '/home';
      if (user?.role == 'Vendor' && !requiresVendor(path)) {
        if (path == '/account') return '/vendor/account';
        if (path == '/account/edit') return '/vendor/profile';
        return '/vendor';
      }
      if (path == '/sign-in') {
        return Uri(
          path: '/auth/login',
          queryParameters: {'redirect': next},
        ).toString();
      }
      if (requiresSession(path) && user == null) {
        return Uri(
          path: '/auth/login',
          queryParameters: {'redirect': safeDestination(state.uri.toString())},
        ).toString();
      }
      if (user != null && ['/auth/login', '/auth/signup'].contains(path)) {
        return user.role == 'Customer' ? next : '/account';
      }
      if (user != null && requiresCustomer(path) && user.role != 'Customer') {
        return '/account';
      }
      if (user != null && requiresVendor(path)) {
        if (user.role != 'Vendor') return '/account';
        if (!vendorAllowsUnapproved(path) &&
            (user.vendor?.verificationStatus != 'Approved' ||
                user.vendor?.active != true)) {
          return '/vendor/verification';
        }
      }
      if ((path == '/auth/reset-password' || path == '/vendor/reset-password') &&
          ref.read(authFlowProvider).resetToken.isEmpty) {
        return requiresVendor(path)
            ? '/vendor/forgot-password'
            : '/auth/forgot-password';
      }
      return null;
    },
    errorBuilder: (context, state) {
      final vendor =
          ref.read(authSessionProvider).asData?.value?.role == 'Vendor';
      return Scaffold(
        appBar: const MarryNestAppBar(title: 'Page unavailable'),
        body: EmptyState(
          title: 'Let’s find your way',
          message: 'This page is not available.',
          action: PrimaryButton(
            label: vendor ? 'Vendor workspace' : 'Home',
            onPressed: () => context.go(vendor ? '/vendor' : '/home'),
          ),
        ),
      );
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/admin', builder: (_, _) => const AdminAccessScreen()),
      GoRoute(path: '/onboarding', redirect: (_, _) => '/home'),
      GoRoute(path: '/categories', builder: (_, _) => const CategoriesScreen()),
      GoRoute(
        path: '/sign-in',
        redirect: (_, state) => Uri(
          path: '/auth/login',
          queryParameters: {
            'redirect': safeDestination(state.uri.queryParameters['next']),
          },
        ).toString(),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (_, state) => LoginScreen(
          redirect: safeDestination(state.uri.queryParameters['redirect']),
        ),
      ),
      GoRoute(
        path: '/auth/signup',
        builder: (_, state) => RegisterScreen(
          vendor: state.uri.queryParameters['role'] == 'vendor',
        ),
      ),
      GoRoute(path: '/auth/verify-email', builder: (_, _) => const OtpScreen()),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/verify-reset-otp',
        builder: (_, _) => const OtpScreen(reset: true),
      ),
      GoRoute(
        path: '/auth/reset-password',
        builder: (_, _) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/terms',
        builder: (_, _) => const LegalScreen(type: 'terms'),
      ),
      GoRoute(
        path: '/privacy',
        builder: (_, _) => const LegalScreen(type: 'privacy'),
      ),
      GoRoute(
        path: '/services/:id',
        builder: (_, s) => ServiceDetailsScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/vendors/:id',
        builder: (_, s) => VendorDetailsScreen(id: s.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'services',
            builder: (_, state) => ExploreScreen(
              showBack: true,
              initialFilters: ExploreFilters(
                vendor: state.pathParameters['id']!,
                vendorName: state.uri.queryParameters['name'] ?? '',
                category: state.uri.queryParameters['category'] ?? '',
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/packages/:id',
        builder: (_, s) => PackageResolutionScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/products/:id',
        builder: (_, s) => ServiceDetailsScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customer/dashboard',
        builder: (_, _) => const CustomerDashboardScreen(),
      ),
      GoRoute(path: '/planning', redirect: (_, _) => '/events'),
      GoRoute(path: '/events', builder: (_, _) => const EventsScreen()),
      GoRoute(
        path: '/events/create',
        builder: (_, _) => const EventFormScreen(),
      ),
      GoRoute(
        path: '/events/:id/edit',
        builder: (_, s) => EventFormScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/events/:id/location',
        builder: (_, s) => EventLocationScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/events/:id',
        builder: (_, s) => EventDetailsScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/services/:id/book',
        builder: (_, s) => BookingFormScreen(
          serviceId: s.pathParameters['id']!,
          packageId: s.uri.queryParameters['package'] ?? '',
          eventId: s.uri.queryParameters['event'] ?? '',
        ),
      ),
      GoRoute(
        path: '/services/:id/buy',
        redirect: (_, s) =>
            '/services/${Uri.encodeComponent(s.pathParameters['id']!)}',
      ),
      GoRoute(
        path: '/bookings/:id/cancel',
        builder: (_, s) =>
            BookingChangeScreen(id: s.pathParameters['id']!, reschedule: false),
      ),
      GoRoute(
        path: '/bookings/:id/reschedule',
        builder: (_, s) =>
            BookingChangeScreen(id: s.pathParameters['id']!, reschedule: true),
      ),
      GoRoute(
        path: '/bookings/:id',
        builder: (_, s) => BookingDetailsScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
      GoRoute(
        path: '/checkout',
        builder: (_, _) => const ProductCheckoutScreen(),
      ),
      GoRoute(path: '/addresses', builder: (_, _) => const AddressesScreen()),
      GoRoute(
        path: '/addresses/create',
        builder: (_, _) => const AddressFormScreen(),
      ),
      GoRoute(
        path: '/addresses/:id/edit',
        builder: (_, s) => AddressFormScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
      GoRoute(
        path: '/orders/:id/tracking',
        builder: (_, s) =>
            OrderDetailsScreen(id: s.pathParameters['id']!, tracking: true),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (_, s) => OrderDetailsScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(path: '/wishlist', builder: (_, _) => const WishlistScreen()),
      GoRoute(
        path: '/payments',
        builder: (_, _) => const PaymentHistoryScreen(),
      ),
      GoRoute(
        path: '/payments/:id',
        builder: (_, s) => TransactionScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(path: '/refunds', builder: (_, _) => const RefundsScreen()),
      GoRoute(
        path: '/pay/:kind/:id',
        builder: (_, s) => PaymentSummaryScreen(
          target: (
            kind: s.pathParameters['kind']!,
            id: s.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/notifications/settings',
        builder: (_, _) => const NotificationPreferencesScreen(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, s) =>
            ChatScreen(id: s.pathParameters['id']!.toLowerCase()),
      ),
      ...vendorRoutes(),
      GoRoute(
        path: '/account/edit',
        builder: (_, _) => const EditProfileScreen(),
      ),
      for (final path in ['/account/settings'])
        GoRoute(
          path: path,
          builder: (_, state) =>
              FeatureAccessScreen(feature: state.uri.path.split('/')[1]),
        ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _CustomerShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'services/:id',
                    builder: (_, s) =>
                        ServiceDetailsScreen(id: s.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
                routes: [
                  GoRoute(
                    path: 'services/:id',
                    builder: (_, s) =>
                        ServiceDetailsScreen(id: s.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/bookings',
                builder: (_, _) => const BookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chat',
                builder: (_, _) => const ConversationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (_, _) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _CustomerShell extends ConsumerWidget {
  const _CustomerShell({required this.shell});
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: shell,
    bottomNavigationBar: AppBottomNavigationBar(
      index: shell.currentIndex,
      onSelected: (index) {
        if (index >= 2 && ref.read(authSessionProvider).asData?.value == null) {
          context.push(
            Uri(
              path: '/auth/login',
              queryParameters: {
                'redirect': [
                  '/home',
                  '/explore',
                  '/bookings',
                  '/chat',
                  '/account',
                ][index],
              },
            ).toString(),
          );
        } else {
          shell.goBranch(index);
        }
      },
    ),
  );
}
