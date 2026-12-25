import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:event_app/features/marketplace/marketplace.dart';
import 'package:event_app/features/marketplace/marketplace_ui.dart';
import 'package:event_app/design_system/components/ui_components.dart';

import '../../design_system/theme/app_theme.dart';
import '../../core/location/device_location_service.dart';

class LocationSelector extends ConsumerWidget {
  const LocationSelector({super.key, this.compact = false, this.anchorContext});
  final bool compact;
  final BuildContext? anchorContext;

  Future<void> _openPicker(BuildContext context) {
    final anchor = (anchorContext ?? context).findRenderObject();
    final anchorBottom = anchor is RenderBox && anchor.hasSize
        ? anchor.localToGlobal(Offset(0, anchor.size.height)).dy + 8
        : MediaQuery.paddingOf(context).top + 8;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: AppColors.stoneInk.withValues(alpha: .18),
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      transitionBuilder: (_, _, _, child) => child,
      pageBuilder: (context, animation, _) => LayoutBuilder(
        builder: (context, viewport) {
          final media = MediaQuery.of(context);
          final bottom =
              math.max(media.padding.bottom, media.viewInsets.bottom) + 12;
          final safeTop = media.padding.top + 8;
          final top = anchorBottom
              .clamp(
                safeTop,
                math.max(safeTop, viewport.maxHeight - bottom - 160),
              )
              .toDouble();
          final height = math.min(
            520.0,
            math.max(0.0, viewport.maxHeight - top - bottom),
          );
          return Stack(
            children: [
              Positioned(
                top: top,
                left: 12,
                right: 12,
                child: FadeTransition(
                  opacity: animation,
                  child: SizeTransition(
                    alignment: Alignment.topCenter,
                    sizeFactor: animation.drive(
                      CurveTween(curve: Curves.easeOutCubic),
                    ),
                    child: SizedBox(
                      height: height,
                      child: Material(
                        key: const ValueKey('location-dropdown-panel'),
                        color: AppColors.warmSurface,
                        elevation: 12,
                        shadowColor: AppColors.stoneInk.withValues(alpha: .16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: const _LocationPicker(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(selectedLocationProvider);
    final detection = ref.watch(currentLocationProvider);
    return TextButton.icon(
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        tapTargetSize: compact
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        alignment: Alignment.centerLeft,
        foregroundColor: AppColors.primary,
      ),
      onPressed: () => _openPicker(context),
      icon: detection.isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(AppIcons.location, size: 18),
      label: Text(
        location?.city ?? 'All locations',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _LocationPicker extends ConsumerWidget {
  const _LocationPicker();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detection = ref.watch(currentLocationProvider);
    final selected = ref.watch(selectedLocationProvider);
    final error = detection.error;
    final needsSettings =
        error is DeviceLocationException &&
        [
          DeviceLocationIssue.deniedForever,
          DeviceLocationIssue.servicesDisabled,
        ].contains(error.issue);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Where is your celebration?')),
            IconButton(
              tooltip: 'Close locations',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(AppIcons.close),
            ),
          ],
        ),
        ListTile(
          leading: const Icon(AppIcons.explore),
          title: Text(
            detection.isLoading
                ? 'Finding your district...'
                : 'Use my current location',
          ),
          subtitle: Text(
            error is DeviceLocationException
                ? error.message
                : detection.isLoading
                ? 'Getting your location from your phone.'
                : 'Allow location access to find your district.',
          ),
          trailing: detection.isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: detection.isLoading || needsSettings
              ? null
              : () async {
                  final applied = await ref
                      .read(currentLocationProvider.notifier)
                      .detect();
                  if (applied && context.mounted) Navigator.pop(context);
                },
        ),
        if (needsSettings)
          TextButton(
            onPressed: () async {
              final opened = await ref
                  .read(currentLocationProvider.notifier)
                  .openSettings();
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Open your device settings to allow location.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Open location settings'),
          ),
        const Divider(),
        ListTile(
          title: const Text('All locations'),
          leading: const Icon(AppIcons.location),
          selected: selected == null,
          onTap: () {
            ref.read(selectedLocationProvider.notifier).select(null);
            Navigator.pop(context);
          },
        ),
        ref
            .watch(locationsProvider)
            .when(
              loading: () => const LoadingIndicator(label: 'Finding locations'),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(locationsProvider),
              ),
              data: (List<MarketplaceLocation> locations) => locations.isEmpty
                  ? const EmptyState(
                      title: 'Locations are taking shape',
                      message: 'Browse all locations while vendors join the marketplace.',
                    )
                  : Column(
                      children: [
                        for (final location in locations)
                          ListTile(
                            title: Text(location.city),
                            selected: selected?.id == location.id,
                            trailing: selected?.id == location.id
                                ? const Icon(AppIcons.check)
                                : null,
                            subtitle: Text(
                              '${location.state}, ${location.country}',
                            ),
                            onTap: () {
                              ref
                                  .read(selectedLocationProvider.notifier)
                                  .select(location);
                              Navigator.pop(context);
                            },
                          ),
                      ],
                    ),
            ),
      ],
    );
  }
}
