import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/vendor_workspace/vendor_workspace_ui.dart';
import '../../features/auth/presentation/screens/legal_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/password_screens.dart';
import '../../features/chat/chat_ui.dart';
import '../../features/notifications/notifications_ui.dart';
import '../../core/theme/vendor_theme.dart';
import '../../core/theme/app_icons.dart';

List<RouteBase> vendorRoutes() => [
  GoRoute(path: '/vendor', redirect: (_, _) => '/vendor/dashboard'),
  for (final type in ['terms', 'privacy'])
    GoRoute(
      path: '/vendor/$type',
      builder: (_, _) => LegalScreen(type: type),
    ),
  GoRoute(
    path: '/vendor/forgot-password',
    builder: (_, _) => const ForgotPasswordScreen(vendor: true),
  ),
  GoRoute(
    path: '/vendor/verify-reset-otp',
    builder: (_, _) => const OtpScreen(reset: true, vendor: true),
  ),
  GoRoute(
    path: '/vendor/reset-password',
    builder: (_, _) => const ResetPasswordScreen(vendor: true),
  ),
  GoRoute(
    path: '/vendor/verification',
    builder: (_, _) => const VendorVerificationScreen(),
  ),
  GoRoute(
    path: '/vendor/onboarding',
    redirect: (_, _) => '/vendor/verification',
  ),
  GoRoute(
    path: '/vendor/profile',
    builder: (_, _) => const VendorProfileScreen(),
  ),
  GoRoute(
    path: '/vendor/business',
    builder: (_, _) => const VendorProfileScreen(business: true),
  ),
  GoRoute(
    path: '/vendor/business/profile',
    redirect: (_, _) => '/vendor/business',
  ),
  GoRoute(
    path: '/vendor/settings',
    builder: (_, _) => const VendorSettingsScreen(),
  ),
  GoRoute(path: '/vendor/media', builder: (_, _) => const VendorMediaScreen()),
  GoRoute(
    path: '/vendor/calendar',
    builder: (_, _) => const VendorCalendarScreen(),
  ),
  GoRoute(
    path: '/vendor/earnings',
    builder: (_, _) => const VendorEarningsScreen(),
  ),
  GoRoute(
    path: '/vendor/analytics',
    builder: (_, _) => const VendorDashboardScreen(analytics: true),
  ),
  GoRoute(
    path: '/vendor/reviews',
    builder: (_, _) => const VendorReviewsScreen(),
  ),
  GoRoute(
    path: '/vendor/inventory',
    builder: (_, _) => const VendorCatalogScreen(inventory: true),
  ),
  GoRoute(path: '/vendor/products', redirect: (_, _) => '/vendor/services'),
  GoRoute(
    path: '/vendor/locations',
    builder: (_, _) => const VendorLocationsScreen(),
  ),
  for (final kind in ['locations', 'offers', 'coupons']) ...[
    GoRoute(
      path: '/vendor/$kind/new',
      builder: (_, _) => VendorResourceEditor(kind: kind),
    ),
    GoRoute(
      path: '/vendor/$kind/:id/edit',
      builder: (_, s) =>
          VendorResourceEditor(kind: kind, id: s.pathParameters['id']!),
    ),
  ],
  for (final section in [
    'packages',
    'items',
    'transactions',
    'settlements',
    'payouts',
    'offers',
    'coupons',
  ])
    GoRoute(
      path: '/vendor/$section',
      builder: (_, _) => VendorRecordsScreen(section: section),
    ),
  GoRoute(
    path: '/vendor/packages/:id/edit',
    builder: (_, s) => VendorPackageEditor(id: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/vendor/notifications',
    builder: (_, _) => const NotificationsScreen(),
  ),
  GoRoute(
    path: '/vendor/notifications/settings',
    builder: (_, _) => const NotificationPreferencesScreen(),
  ),
  GoRoute(path: '/vendor/messages', redirect: (_, _) => '/vendor/chat'),
  GoRoute(path: '/vendor/bookings/all', redirect: (_, _) => '/vendor/bookings'),
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => _VendorShell(shell: shell),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/vendor/dashboard',
            builder: (_, _) => const VendorDashboardScreen(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/vendor/services',
            builder: (_, _) => const VendorCatalogScreen(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, _) => const VendorServiceEditor(),
              ),
              GoRoute(
                path: ':id',
                builder: (_, s) =>
                    VendorServiceScreen(id: s.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, s) =>
                        VendorServiceEditor(id: s.pathParameters['id']!),
                  ),
                  GoRoute(
                    path: 'media',
                    builder: (_, s) =>
                        VendorMediaScreen(serviceId: s.pathParameters['id']!),
                  ),
                  GoRoute(
                    path: 'packages',
                    builder: (_, s) => VendorPackagesScreen(
                      serviceId: s.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (_, s) => VendorPackageEditor(
                          serviceId: s.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'availability',
                    builder: (_, s) => VendorCalendarScreen(
                      serviceId: s.pathParameters['id']!,
                    ),
                  ),
                  GoRoute(
                    path: 'performance',
                    builder: (_, s) =>
                        VendorPerformanceScreen(id: s.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/vendor/bookings',
            builder: (_, _) => const VendorBookingsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) =>
                    VendorBookingScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/vendor/orders',
            builder: (_, _) => const VendorBookingsScreen(orders: true),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) =>
                    VendorOrderScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/vendor/chat',
            builder: (_, _) => const ConversationsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) =>
                    ChatScreen(id: s.pathParameters['id']!.toLowerCase()),
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/vendor/account',
            builder: (_, _) => const VendorSettingsScreen(),
          ),
        ],
      ),
    ],
  ),
];

class _VendorShell extends StatelessWidget {
  const _VendorShell({required this.shell});
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context) => Theme(
    data: vendorTheme(),
    child: Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i),
        destinations: const [
          NavigationDestination(icon: Icon(AppIcons.grid), label: 'Dashboard'),
          NavigationDestination(icon: Icon(AppIcons.store), label: 'Services'),
          NavigationDestination(
            icon: Icon(AppIcons.calendar),
            label: 'Bookings',
          ),
          NavigationDestination(icon: Icon(AppIcons.chat), label: 'Messages'),
          NavigationDestination(icon: Icon(AppIcons.user), label: 'Account'),
        ],
      ),
    ),
  );
}
