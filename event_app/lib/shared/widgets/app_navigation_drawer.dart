import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../features/marketplace/marketplace_ui.dart';

const _drawerInk = Color(0xFF52665B);
const _drawerIcon = Color(0xFF7C8D82);
const _drawerSelected = Color(0xFFF0F4F1);
const _drawerDivider = Color(0xFFE7ECE8);

Future<void> showAppNavigationDrawer(BuildContext context) {
  final router = GoRouter.of(context);
  final currentPath = router.routeInformationProvider.value.uri.path;
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.stoneInk.withValues(alpha: .4),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 420),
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
        begin: const Offset(-.6, 0),
        end: Offset.zero,
      ).animate(animation.drive(CurveTween(curve: Curves.easeOutCubic))),
      child: child,
    ),
  );
}

class _AppNavigationDrawer extends ConsumerWidget {
  const _AppNavigationDrawer({
    required this.router,
    required this.currentPath,
    required this.animation,
  });
  final GoRouter router;
  final String currentPath;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(exploreFiltersProvider).type;
    void open(String path, {String type = ''}) {
      if (type.isNotEmpty) {
        ref.read(exploreFiltersProvider.notifier).openType(type);
      }
      Navigator.of(context).pop();
      router.go(path);
    }

    return Drawer(
      key: const ValueKey('app-navigation-drawer'),
      width: MediaQuery.sizeOf(context).width * .6,
      elevation: 0,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      semanticLabel: 'Main navigation',
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DrawerEntrance(
              animation: animation,
              step: 0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Image.asset(
                          AppAssets.logo,
                          width: 120,
                          height: 44,
                          fit: BoxFit.contain,
                          semanticLabel: 'MarryNest',
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close navigation',
                      style: IconButton.styleFrom(foregroundColor: _drawerIcon),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(AppIcons.close, size: 18),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                children: [
                  for (final (sectionIndex, section) in const [
                    (
                      title: 'DISCOVER',
                      items: [
                        (
                          label: 'Home',
                          path: '/home',
                          type: '',
                          icon: AppIcons.home,
                        ),
                        (
                          label: 'Vendors',
                          path: '/explore',
                          type: 'vendors',
                          icon: AppIcons.store,
                        ),
                      ],
                    ),
                    (
                      title: 'MARKETPLACE',
                      items: [
                        (
                          label: 'Services',
                          path: '/explore',
                          type: 'services',
                          icon: AppIcons.services,
                        ),
                        (
                          label: 'All categories',
                          path: '/categories',
                          type: '',
                          icon: AppIcons.categories,
                        ),
                        (
                          label: 'Packages',
                          path: '/explore',
                          type: 'packages',
                          icon: AppIcons.gift,
                        ),
                      ],
                    ),
                  ].indexed) ...[
                    if (sectionIndex > 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Divider(height: 1, color: _drawerDivider),
                      ),
                    _DrawerEntrance(
                      animation: animation,
                      step: sectionIndex * 3,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Text(
                          section.title,
                          style: const TextStyle(
                            color: _drawerIcon,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.7,
                          ),
                        ),
                      ),
                    ),
                    for (final (index, item) in section.items.indexed)
                      _DrawerEntrance(
                        animation: animation,
                        step: sectionIndex * 3 + index + 1,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: _NavigationItem(
                            label: item.label,
                            icon: item.icon,
                            selected: item.type.isEmpty
                                ? currentPath == item.path
                                : currentPath == '/explore' &&
                                      type == item.type,
                            onTap: () => open(item.path, type: item.type),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    final start = step * .045;
    final reveal = animation.drive(
      CurveTween(
        curve: Interval(start, start + .6, curve: Curves.easeOutCubic),
      ),
    );
    return FadeTransition(
      opacity: reveal,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(.08, .05),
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
  final VoidCallback onTap;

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
    return Semantics(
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
                : (_hovered ? const Color(0xFFF7F9F7) : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: widget.onTap,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onHover: (hovered) => setState(() => _hovered = hovered),
              splashFactory: InkRipple.splashFactory,
              splashColor: _drawerIcon.withValues(alpha: .12),
              highlightColor: _drawerSelected,
              hoverColor: Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 50),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.icon,
                        size: 20,
                        color: selected ? _drawerInk : _drawerIcon,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          widget.label,
                          style: TextStyle(
                            color: _drawerInk,
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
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
