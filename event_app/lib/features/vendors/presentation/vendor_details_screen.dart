import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/app_feedback.dart';

import '../../../core/theme/app_theme.dart';
import '../../../design_system/components/ui_components.dart';
import '../../../shared/widgets/website_header.dart';
import '../../chat/chat_ui.dart';
import '../../marketplace/marketplace.dart';
import '../../marketplace/marketplace_ui.dart';
import '../../wishlist/wishlist_ui.dart';
import 'vendor_reviews_sheet.dart';

class VendorDetailsScreen extends ConsumerWidget {
  const VendorDetailsScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(vendorDetailsProvider(id));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(WebsiteHeader.heightFor(ref)),
        child: const SafeArea(child: WebsiteHeader(showBack: true)),
      ),
      body: SafeArea(
        bottom: false,
        child: PageBody(
          child: profile.when(
            loading: () => const SingleChildScrollView(
              padding: AppSpace.page,
              child: LoadingSkeleton(),
            ),
            error: (error, _) => SingleChildScrollView(
              padding: AppSpace.page,
              child: ErrorState(
                error: error,
                onRetry: () => ref.invalidate(vendorDetailsProvider(id)),
              ),
            ),
            data: (details) => _VendorProfile(
              key: ValueKey(details.vendor.id),
              details: details,
            ),
          ),
        ),
      ),
      bottomNavigationBar: profile.asData == null ? null : _ContactBar(id: id),
    );
  }
}

class _ContactBar extends StatelessWidget {
  const _ContactBar({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: StartConversationButton(
          contextData: {'vendorId': id},
          label: 'Message vendor',
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.surface,
            disabledBackgroundColor: AppColors.blush,
            minimumSize: const Size(44, 50),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    ),
  );
}

class _VendorProfile extends ConsumerStatefulWidget {
  const _VendorProfile({super.key, required this.details});
  final VendorDetails details;
  @override
  ConsumerState<_VendorProfile> createState() => _VendorProfileState();
}

class _VendorProfileState extends ConsumerState<_VendorProfile> {
  final _overview = GlobalKey(), _services = GlobalKey();
  String _section = 'Overview';
  String? _openingSpeciality;
  bool _aboutExpanded = false;
  bool _specialitiesExpanded = true;
  bool _servicesExpanded = true;

  void _openReviews() => showVendorReviews(context, widget.details.vendor);

  void _scrollTo(GlobalKey target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final targetContext = target.currentContext;
      if (targetContext == null) return;
      Scrollable.ensureVisible(
        targetContext,
        alignment: .02,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _openSection(String label, GlobalKey target) {
    setState(() {
      _section = label;
      if (label == 'Overview') _aboutExpanded = true;
      if (label == 'Services') {
        _servicesExpanded = true;
      }
    });
    _scrollTo(target);
  }

  Future<void> _openSpeciality(MarketplaceCategory speciality) async {
    if (_openingSpeciality != null) return;
    setState(() => _openingSpeciality = speciality.name);
    try {
      final catalog = await ref.read(catalogProvider.future);
      if (!mounted) return;
      final category = catalog.categories
          .where(
            (category) =>
                category.name.trim().toLowerCase() ==
                speciality.name.trim().toLowerCase(),
          )
          .firstOrNull;
      if (category == null || category.id.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const AppSnackBar(
            content: Text('This speciality is currently unavailable.'),
          ),
        );
        return;
      }
      final vendor = widget.details.vendor;
      context.push(
        Uri(
          path: '/vendors/${Uri.encodeComponent(vendor.id)}/services',
          queryParameters: {'category': category.id, 'name': vendor.name},
        ).toString(),
      );
    } catch (_) {
      if (!mounted) return;
      ref.invalidate(catalogProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const AppSnackBar(
          content: Text('Could not load categories. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingSpeciality = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the category lookup alive while a speciality is being opened.
    ref.watch(catalogProvider);
    final details = widget.details;
    final services = details.services;
    return SingleChildScrollView(
      key: const PageStorageKey('vendor-profile-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProfileHero(details: details, onReviews: _openReviews),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in [
                  (label: 'Overview', key: _overview, icon: AppIcons.store),
                  (label: 'Services', key: _services, icon: AppIcons.services),
                  (label: 'Reviews', key: null, icon: AppIcons.star),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: ValueKey(
                        'vendor-section-${item.label.toLowerCase()}',
                      ),
                      label: Text(item.label),
                      avatar: Icon(
                        item.icon,
                        size: 15,
                        color: _section == item.label
                            ? AppColors.surface
                            : AppColors.primary,
                      ),
                      selected: _section == item.label,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _section == item.label
                            ? AppColors.surface
                            : AppColors.homeText,
                      ),
                      side: BorderSide(
                        color: _section == item.label
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                      onSelected: (_) => item.key == null
                          ? _openReviews()
                          : _openSection(item.label, item.key!),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Material(
            key: const ValueKey('vendor-information-panel'),
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProfileAccordion(
                  key: _overview,
                  headerKey: const ValueKey('vendor-about-toggle'),
                  title: 'About the business',
                  icon: AppIcons.store,
                  expanded: _aboutExpanded,
                  onToggle: () =>
                      setState(() => _aboutExpanded = !_aboutExpanded),
                  child: Text(
                    details.vendor.description?.trim().isNotEmpty == true
                        ? details.vendor.description!.trim()
                        : 'This vendor has not added a business description yet.',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.7,
                      color: AppColors.homeText,
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                _ProfileAccordion(
                  headerKey: const ValueKey('vendor-specialities-toggle'),
                  title: 'Specialities',
                  icon: AppIcons.categories,
                  count: details.categories.length,
                  expanded: _specialitiesExpanded,
                  onToggle: () => setState(
                    () => _specialitiesExpanded = !_specialitiesExpanded,
                  ),
                  child: details.categories.isEmpty
                      ? const Text(
                          'This vendor has not added any specialities yet.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Choose a speciality to explore this vendor\'s services.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final category in details.categories)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Semantics(
                                      child: Material(
                                        color: AppColors.background,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          side: const BorderSide(
                                            color: AppColors.linkBorder,
                                          ),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                          key: ValueKey(
                                            'vendor-speciality-${category.name}',
                                          ),
                                          onTap: _openingSpeciality != null
                                              ? null
                                              : () => _openSpeciality(category),
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minHeight: 52,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 13,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      category.name,
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        height: 1.5,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color:
                                                            AppColors.homeText,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  if (_openingSpeciality ==
                                                      category.name)
                                                    const SizedBox.square(
                                                      dimension: 18,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                          ),
                                                    )
                                                  else
                                                    const Icon(
                                                      AppIcons.chevronRight,
                                                      size: 18,
                                                      color: AppColors.primary,
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                ),
                const Divider(height: 1, color: AppColors.border),
                _ProfileAccordion(
                  key: _services,
                  headerKey: const ValueKey('vendor-services-toggle'),
                  title: 'Services',
                  icon: AppIcons.services,
                  count: services.length,
                  expanded: _servicesExpanded,
                  onToggle: () =>
                      setState(() => _servicesExpanded = !_servicesExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Explore this vendor\'s published offerings.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (services.isEmpty)
                        _ProfileEmpty(
                          icon: AppIcons.services,
                          title: 'No published services yet',
                          description:
                              'New services from this vendor will appear here.',
                        )
                      else
                        ResponsiveCards(
                          minimumWidth: 140,
                          children: [
                            for (final service in services.take(6))
                              ServiceCard(
                                listing: service,
                                onTap: () => openListing(context, service),
                              ),
                          ],
                        ),
                    ],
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

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.details, required this.onReviews});
  final VendorDetails details;
  final VoidCallback onReviews;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final vendor = details.vendor;
      final coverHeight = (bounds.maxWidth / 1.65).clamp(180.0, 320.0);
      return Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: coverHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MarketplaceNetworkImage(
                    url: vendor.coverImage ?? vendor.image,
                    label: vendor.name,
                    iconOnlyFallback: true,
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0x33000000)],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: MarketplaceWishlistButton(
                      id: vendor.id,
                      type: 'Vendor',
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(10, coverHeight - 24, 10, 0),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: .05),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'VENDOR PROFILE',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 1.7,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    vendor.name,
                    style: const TextStyle(
                      fontSize: 22,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.6,
                      color: AppColors.heading,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (vendor.city?.trim().isNotEmpty == true) ...[
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(
                                AppIcons.location,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  vendor.city!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        flex: 2,
                        child: OutlinedButton(
                          key: const ValueKey('vendor-rating-button'),
                          onPressed: onReviews,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.background,
                            foregroundColor: AppColors.primary,
                            side: BorderSide(
                              color: AppColors.primary.withValues(alpha: .35),
                            ),
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Icon(
                                Icons.star,
                                size: 14,
                                color: AppColors.rating,
                              ),
                              Text(
                                vendor.reviews > 0 && vendor.rating != null
                                    ? vendor.rating!.toStringAsFixed(1)
                                    : 'No ratings yet',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.heading,
                                ),
                              ),
                              Text(
                                '${vendor.reviews} ${vendor.reviews == 1 ? 'review' : 'reviews'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                              const Text(
                                'View reviews',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Icon(AppIcons.chevronRight, size: 14),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1, color: AppColors.rule),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileMetric(
                          value: details.services.length,
                          label: 'Published services',
                          icon: AppIcons.services,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ProfileMetric(
                          value: details.categories.length,
                          label: 'Specialities',
                          icon: AppIcons.categories,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({
    required this.value,
    required this.label,
    required this.icon,
  });
  final int value;
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 17, color: AppColors.primary),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 16,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                height: 1.4,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ProfileAccordion extends StatelessWidget {
  const _ProfileAccordion({
    super.key,
    required this.headerKey,
    required this.title,
    required this.icon,
    required this.expanded,
    required this.onToggle,
    required this.child,
    this.count,
  });
  final Key headerKey;
  final String title;
  final IconData icon;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;
  final int? count;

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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 10),
                AnimatedRotation(
                  turns: expanded ? .5 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  child: const Icon(
                    AppIcons.chevron,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      if (expanded)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: child,
        ),
    ],
  );
}

class _ProfileEmpty extends StatelessWidget {
  const _ProfileEmpty({
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title, description;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      children: [
        Icon(icon, size: 28, color: AppColors.muted),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.heading,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            height: 1.6,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );
}
