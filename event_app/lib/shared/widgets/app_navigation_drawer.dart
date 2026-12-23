import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../design_system/components/ui_components.dart';
import '../../features/auth/auth.dart';
import '../../features/auth/auth_ui.dart';
import '../../features/marketplace/marketplace_ui.dart';

const _drawerInk = Color(0xFF2C3730);
const _drawerIcon = Color(0xFF7C8D82);
const _drawerSage = Color(0xFF7B9181);
const _drawerSageDark = Color(0xFF667E6E);
const _drawerSelected = Color(0xFFEEF2EE);
const _drawerDivider = Color(0xFFE5EAE5);

Future<void> showAppNavigationDrawer(BuildContext context) {
  final router = GoRouter.of(context);
  final currentPath = router.routeInformationProvider.value.uri.path;
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.stoneInk.withValues(alpha: .35),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 360),
    pageBuilder: (_, animation, _) => Align(
      alignment: Alignment.centerLeft,
      child: _AppNavigationDrawer(
        router: router,
        currentPath: currentPath,
        animation: animation,
      ),
    ),
    transitionBuilder: (_, animation, _, child) => SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(animation.drive(CurveTween(curve: Curves.easeOutCubic))),
      child: child,
    ),
  );
}

class _AppNavigationDrawer extends ConsumerStatefulWidget {
  const _AppNavigationDrawer({
    required this.router,
    required this.currentPath,
    required this.animation,
  });
  final GoRouter router;
  final String currentPath;
  final Animation<double> animation;
  @override
  ConsumerState<_AppNavigationDrawer> createState() =>
      _AppNavigationDrawerState();
}

class _AppNavigationDrawerState extends ConsumerState<_AppNavigationDrawer> {
  bool _marketplaceExpanded = true,
      _accountExpanded = false,
      _signingOut = false;

  void _open(String path, {String type = '', bool push = false}) {
    if (_signingOut) return;
    if (type.isNotEmpty) {
      ref.read(exploreFiltersProvider.notifier).openType(type);
    }
    Navigator.of(context).pop();
    if (push) {
      widget.router.push(path);
    } else {
      widget.router.go(path);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Log out',
      message: 'Sign out of your MarryNest account?',
      confirmLabel: 'Log out',
    );
    if (!confirmed || !mounted) return;
    setState(() => _signingOut = true);
    Object? failure;
    try {
      await ref.read(authSessionProvider.notifier).signOut();
    } catch (error) {
      failure = error;
    }
    if (!mounted) return;
    ref.read(authFlowProvider.notifier).clear();
    showAppSnackbar(
      context,
      failure == null ? 'Signed out.' : 'Signed out on this device. Server revocation could not be confirmed.',
    );
    Navigator.of(context).pop();
    widget.router.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authSessionProvider).asData?.value;
    final type = ref.watch(exploreFiltersProvider).type;
    final vendor = user?.role == 'Vendor';
    var step = 0;
    Widget link(String label, String path, IconData icon, {String kind = ''}) =>
        _DrawerEntrance(
          animation: widget.animation,
          step: ++step,
          child: _NavigationItem(
            label: label,
            icon: icon,
            selected: kind.isEmpty
                ? widget.currentPath == path
                : widget.currentPath == '/explore' && type == kind,
            onTap: _signingOut ? null : () => _open(path, type: kind),
          ),
        );
    return Drawer(
      key: const ValueKey('app-navigation-drawer'),
      width: (MediaQuery.sizeOf(context).width * .88).clamp(0.0, 360.0),
      elevation: 0,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      semanticLabel: 'Main navigation',
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(22)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DrawerHeader(
              user: user,
              onClose: () => Navigator.of(context).pop(),
              onAccount: () => _open(
                user == null ? '/auth/login' : '/account',
                push: user == null,
              ),
            ),
            Expanded(
              child: ListView(
                key: const PageStorageKey('main-drawer-menu'),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Text(
                      'DISCOVER',
                      style: TextStyle(
                        fontSize: 9.5,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.8,
                        color: _drawerIcon,
                      ),
                    ),
                  ),
                  link('Home', '/home', AppIcons.home),
                  link('Vendors', '/explore', AppIcons.store, kind: 'vendors'),
                  const SizedBox(height: 12),
                  _DrawerGroup(
                    headerKey: const ValueKey('drawer-marketplace-toggle'),
                    label: 'MARKETPLACE',
                    expanded: _marketplaceExpanded,
                    onToggle: () => setState(
                      () => _marketplaceExpanded = !_marketplaceExpanded,
                    ),
                    children: [
                      link(
                        'Services',
                        '/explore',
                        AppIcons.services,
                        kind: 'services',
                      ),
                      link(
                        'All categories',
                        '/categories',
                        AppIcons.categories,
                      ),
                      link(
                        'Packages',
                        '/explore',
                        AppIcons.gift,
                        kind: 'packages',
                      ),
                    ],
                  ),
                  if (user != null) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: _drawerDivider),
                    ),
                    _DrawerGroup(
                      headerKey: const ValueKey('drawer-account-toggle'),
                      label: vendor ? 'MY BUSINESS' : 'MY ACCOUNT',
                      expanded: _accountExpanded,
                      onToggle: () =>
                          setState(() => _accountExpanded = !_accountExpanded),
                      children: [
                        link(
                          'Dashboard',
                          vendor ? '/vendor/dashboard' : '/customer/dashboard',
                          AppIcons.grid,
                        ),
                        if (!vendor)
                          link('My events', '/events', AppIcons.calendar),
                        link(
                          'My bookings',
                          vendor ? '/vendor/bookings' : '/bookings',
                          AppIcons.calendar,
                        ),
                        link(
                          'My orders',
                          vendor ? '/vendor/orders' : '/orders',
                          AppIcons.shoppingCart,
                        ),
                        link(
                          'Messages',
                          vendor ? '/vendor/chat' : '/chat',
                          AppIcons.chat,
                        ),
                        link(
                          'Notifications',
                          vendor ? '/vendor/notifications' : '/notifications',
                          AppIcons.notification,
                        ),
                        if (!vendor) ...[
                          link('Wishlist', '/wishlist', AppIcons.heart),
                          link('Addresses', '/addresses', AppIcons.location),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            _DrawerEntrance(
              animation: widget.animation,
              step: 4,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: _drawerDivider)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (user != null) ...[
                      _NavigationItem(
                        label: 'Account settings',
                        icon: Icons.settings_outlined,
                        selected: false,
                        onTap: _signingOut
                            ? null
                            : () => _open(
                                vendor ? '/vendor/settings' : '/account',
                              ),
                      ),
                      _NavigationItem(
                        label: _signingOut ? 'Signing out...' : 'Log out',
                        icon: AppIcons.logout,
                        selected: false,
                        onTap: _signingOut ? null : _signOut,
                      ),
                    ] else ...[
                      FilledButton(
                        onPressed: () => _open('/auth/login', push: true),
                        style: FilledButton.styleFrom(
                          backgroundColor: _drawerSage,
                          foregroundColor: AppColors.surface,
                          minimumSize: const Size(44, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Sign in',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _open('/auth/signup', push: true),
                        style: TextButton.styleFrom(
                          foregroundColor: _drawerInk,
                        ),
                        child: const Text(
                          'Create an account',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    const Text(
                      'Made for your forever',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.5,
                        color: _drawerIcon,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.user,
    required this.onClose,
    required this.onAccount,
  });
  final AuthUser? user;
  final VoidCallback onClose, onAccount;

  @override
  Widget build(BuildContext context) {
    final name = user == null
        ? 'Welcome to MarryNest'
        : [
            user!.firstName,
            user!.lastName ?? '',
          ].where((part) => part.trim().isNotEmpty).join(' ');
    return Container(
      key: const ValueKey('drawer-profile-header'),
      padding: const EdgeInsets.fromLTRB(22, 16, 12, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_drawerSage, _drawerSageDark],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MarryNest',
                      textScaler: TextScaler.noScaling,
                      style: AppTypography.display.copyWith(
                        fontSize: 27,
                        color: AppColors.surface,
                        letterSpacing: -.6,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'EVER AFTER BEGINS',
                      style: TextStyle(
                        fontSize: 8,
                        height: 1.6,
                        letterSpacing: 1.45,
                        fontWeight: FontWeight.w500,
                        color: AppColors.surface.withValues(alpha: .8),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close navigation',
                onPressed: onClose,
                style: IconButton.styleFrom(foregroundColor: AppColors.surface),
                icon: const Icon(AppIcons.close, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Semantics(
            button: true,
            label: user == null
                ? 'Sign in to your account'
                : 'Open your account',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAccount,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface.withValues(alpha: .15),
                          border: Border.all(
                            color: AppColors.surface.withValues(alpha: .8),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: user == null || name.trim().isEmpty
                              ? const Icon(
                                  AppIcons.user,
                                  size: 24,
                                  color: AppColors.surface,
                                )
                              : Text(
                                  name.trim().characters.first.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.surface,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? 'My account' : name,
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                                color: AppColors.surface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user?.role ?? 'Your beautiful beginning',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.5,
                                color: AppColors.surface.withValues(alpha: .85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerGroup extends StatelessWidget {
  const _DrawerGroup({
    required this.headerKey,
    required this.label,
    required this.expanded,
    required this.onToggle,
    required this.children,
  });
  final Key headerKey;
  final String label;
  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        button: true,
        expanded: expanded,
        child: InkWell(
          key: headerKey,
          onTap: onToggle,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 9.5,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.8,
                      color: _drawerIcon,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: expanded ? 0 : -.25,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: const Icon(
                    AppIcons.chevron,
                    size: 16,
                    color: _drawerIcon,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      if (expanded) ...children,
    ],
  );
}

class _DrawerEntrance extends StatelessWidget {
  const _DrawerEntrance({
    required this.animation,
    required this.step,
    required this.child,
  });
  final Animation<double> animation;
  final int step;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final start = (step * .04).clamp(0.0, .32);
    final reveal = animation.drive(
      CurveTween(
        curve: Interval(start, start + .6, curve: Curves.easeOutCubic),
      ),
    );
    return FadeTransition(
      opacity: reveal,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(.06, .025),
          end: Offset.zero,
        ).animate(reveal),
        child: child,
      ),
    );
  }
}

class _NavigationItem extends StatefulWidget {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;
  @override
  State<_NavigationItem> createState() => _NavigationItemState();
}

class _NavigationItemState extends State<_NavigationItem> {
  bool _pressed = false, _hovered = false;
  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        child: AnimatedScale(
          scale: _pressed ? .985 : 1,
          duration: duration,
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: duration,
            decoration: BoxDecoration(
              color: selected
                  ? _drawerSelected
                  : _hovered
                  ? _drawerSelected.withValues(alpha: .65)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                onTap: widget.onTap,
                onTapDown: widget.onTap == null
                    ? null
                    : (_) => setState(() => _pressed = true),
                onTapUp: (_) => setState(() => _pressed = false),
                onTapCancel: () => setState(() => _pressed = false),
                onHover: (hovered) => setState(() => _hovered = hovered),
                splashFactory: InkRipple.splashFactory,
                splashColor: _drawerSage.withValues(alpha: .12),
                highlightColor: _drawerSelected,
                hoverColor: Colors.transparent,
                borderRadius: BorderRadius.circular(13),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 58),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: selected ? _drawerSage : _drawerSelected,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            widget.icon,
                            size: 19,
                            color: selected
                                ? AppColors.surface
                                : _drawerSageDark,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            widget.label,
                            style: TextStyle(
                              color: _drawerInk,
                              fontSize: 13.5,
                              height: 1.4,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          AppIcons.chevronRight,
                          size: 15,
                          color: _drawerIcon,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
