import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../auth.dart';
import '../viewmodels/session_controller.dart';

const _supportEmail = 'support.marrynest@gmail.com';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _refreshing = false;
  bool _signingOut = false;

  Future<void> _refresh() async {
    if (_refreshing || _signingOut) return;
    setState(() => _refreshing = true);
    try {
      final refreshed = await ref
          .read(authSessionProvider.notifier)
          .refreshSession();
      if (!mounted) return;
      showAppSnackbar(
        context,
        refreshed
            ? 'Account refreshed.'
            : 'Unable to refresh your account. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut || _refreshing) return;
    setState(() => _signingOut = true);
    try {
      final confirm = await showConfirmationDialog(
        context,
        title: 'Logout',
        message: 'Sign out of your MarryNest account?',
        confirmLabel: 'Logout',
      );
      if (!confirm || !mounted) return;
      Object? failure;
      try {
        await ref.read(authSessionProvider.notifier).signOut();
      } catch (error) {
        failure = error;
      }
      if (!mounted) return;
      ref.read(authFlowProvider.notifier).clear();
      context.go('/home');
      showAppSnackbar(
        context,
        failure == null ? 'Signed out.' : 'Signed out on this device. Server revocation could not be confirmed.',
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    return Scaffold(
      appBar: MarryNestAppBar(
        title: 'My Account',
        actions: [
          if (session.asData?.value != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: IconButton(
                tooltip: 'Refresh account',
                onPressed: _refreshing || _signingOut ? null : _refresh,
                icon: _refreshing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(AppIcons.refresh, size: 20),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: session.when(
          loading: () => const LoadingIndicator(label: 'Loading account…'),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(authSessionProvider),
          ),
          data: (user) => user == null
              ? ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    PrimaryButton(
                      label: 'Sign in',
                      onPressed: () => context.push('/auth/login'),
                    ),
                    const SizedBox(height: 20),
                    const _SupportContact(),
                  ],
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  color: AppColors.primary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _ProfileCard(
                                user: user,
                                onEdit: _refreshing || _signingOut
                                    ? null
                                    : () => context.push('/account/edit'),
                                photoUrl: ref
                                    .watch(appConfigProvider)
                                    .mediaUrl(user.profilePhotoUrl),
                              ),
                              if (user.vendor != null) ...[
                                const SizedBox(height: 20),
                                _VendorCard(vendor: user.vendor!),
                              ],
                              if (user.role == 'Customer') ...[
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: _GroupHeading('Your celebration'),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          context.push('/customer/dashboard'),
                                      child: const Text('Dashboard →'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const _ShortcutGrid(),
                                const SizedBox(height: 24),
                                const _GroupHeading('Account & preferences'),
                                const SizedBox(height: 12),
                                _AccountLinks(user: user),
                              ],
                              const SizedBox(height: 20),
                              const _SupportContact(),
                              const SizedBox(height: 20),
                              OutlinedButton.icon(
                                onPressed: _signingOut || _refreshing
                                    ? null
                                    : _signOut,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppRadius.card,
                                  ),
                                ),
                                icon: const Icon(AppIcons.logout, size: 18),
                                label: Text(
                                  _signingOut ? 'Signing out…' : 'Logout',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _SupportContact extends StatelessWidget {
  const _SupportContact();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.homeBorder),
      borderRadius: AppRadius.photo,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _GroupHeading('Customer support'),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(AppIcons.mail, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            const Expanded(
              child: SelectableText(
                _supportEmail,
                style: TextStyle(fontSize: 12, color: AppColors.primary),
              ),
            ),
            IconButton(
              tooltip: 'Copy support email',
              icon: const Icon(AppIcons.document, size: 18),
              onPressed: () async {
                await Clipboard.setData(
                  const ClipboardData(text: _supportEmail),
                );
                if (context.mounted) {
                  showAppSnackbar(context, 'Support email copied.');
                }
              },
            ),
          ],
        ),
      ],
    ),
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user, this.photoUrl, this.onEdit});
  final AuthUser user;
  final String? photoUrl;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final name = '${user.firstName} ${user.lastName ?? ''}'.trim();
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
    final fallback = Center(
      child: initials.isEmpty
          ? const Icon(AppIcons.user, color: AppColors.primary)
          : Text(
              initials,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
    );
    return Container(
      key: const ValueKey('account-profile-card'),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.homeBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.authRoleSelected, AppColors.warmSurface],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.blush,
                      border: Border.all(color: AppColors.surface, width: 3),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: photoUrl == null
                        ? fallback
                        : Image.network(
                            photoUrl!,
                            fit: BoxFit.cover,
                            frameBuilder: (_, child, frame, synchronous) =>
                                synchronous || frame != null ? child : fallback,
                            errorBuilder: (_, _, _) => fallback,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'My Account' : name,
                        style: const TextStyle(
                          fontSize: 22,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -.5,
                          color: AppColors.heading,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.positiveSurface,
                          borderRadius: AppRadius.pill,
                        ),
                        child: Text(
                          user.role,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.workspacePrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.rule),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 9, 18, 11),
            child: Column(
              children: [
                for (final contact in [
                  (AppIcons.mail, user.email),
                  if (user.phone?.trim().isNotEmpty ?? false)
                    (AppIcons.phone, user.phone!),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            contact.$1,
                            size: 15,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            contact.$2,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(AppIcons.user, size: 17),
                    label: const Text('Edit profile'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: -.3,
      color: AppColors.heading,
    ),
  );
}

class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final singleColumn =
          bounds.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(14) > 21;
      final width = singleColumn ? bounds.maxWidth : (bounds.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final item in const [
            ('Wishlist', 'Your saved favourites', AppIcons.heart, '/wishlist'),
            (
              'My Bookings',
              'Your reserved services',
              AppIcons.calendar,
              '/bookings',
            ),
            ('My Cart', 'Ready when you are', AppIcons.shoppingCart, '/cart'),
            ('My Orders', 'Track your purchases', AppIcons.cart, '/orders'),
          ])
            SizedBox(
              width: width,
              child: Material(
                color: AppColors.surface,
                shape: const RoundedRectangleBorder(
                  side: BorderSide(color: AppColors.homeBorder),
                  borderRadius: AppRadius.photo,
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => item.$4 == '/bookings'
                      ? context.go(item.$4)
                      : context.push(item.$4),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _IconTile(item.$3),
                        const SizedBox(height: 10),
                        Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.heading,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.$2,
                          style: const TextStyle(fontSize: 10, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: const BoxDecoration(
      color: AppColors.authRoleSelected,
      borderRadius: AppRadius.card,
    ),
    child: Icon(icon, size: 18, color: AppColors.primary),
  );
}

class _AccountLinks extends StatelessWidget {
  const _AccountLinks({required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: AppColors.homeBorder),
      borderRadius: AppRadius.photo,
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (index, item) in const [
          ('My Events', AppIcons.flower, '/events'),
          ('Payments', AppIcons.money, '/payments'),
          ('Notifications', AppIcons.notification, '/notifications'),
          ('Addresses', AppIcons.location, '/addresses'),
        ].indexed) ...[
          if (index > 0)
            const Padding(
              padding: EdgeInsets.only(left: 60, right: 14),
              child: Divider(height: 1, color: AppColors.rule),
            ),
          InkWell(
            onTap: () => context.push(item.$3),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  _IconTile(item.$2),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink,
                          ),
                        ),
                        if (item.$3 == '/notifications' &&
                            (user.unreadNotificationCount ?? 0) > 0)
                          Semantics(
                            label:
                                '${user.unreadNotificationCount} unread notifications',
                            child: ExcludeSemantics(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.blush,
                                  borderRadius: AppRadius.pill,
                                ),
                                child: Text(
                                  user.unreadNotificationCount! > 99
                                      ? '99+'
                                      : '${user.unreadNotificationCount}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    AppIcons.chevronRight,
                    size: 16,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _VendorCard extends StatelessWidget {
  const _VendorCard({required this.vendor});
  final VendorIdentity vendor;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: AppSpace.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _GroupHeading('Application status'),
          const SizedBox(height: 10),
          Text(vendor.businessName),
          const SizedBox(height: 6),
          StatusBadge(label: vendor.verificationStatus),
          if (vendor.rejectionReason != null) Text(vendor.rejectionReason!),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => context.push('/vendor'),
            icon: const Icon(AppIcons.store, size: 18),
            label: const Text('Open vendor workspace'),
          ),
        ],
      ),
    ),
  );
}
