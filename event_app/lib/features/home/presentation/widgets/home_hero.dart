import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_theme.dart';

class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.onExplore,
    this.onVenue,
    this.onSearch,
    this.categoryPicker,
    this.locationPicker,
    this.animate = true,
    this.viewportHeight,
  });
  final VoidCallback onExplore;
  final VoidCallback? onVenue, onSearch;
  final Widget? categoryPicker, locationPicker;
  final bool animate;
  final double? viewportHeight;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              Positioned.fill(
                child: _HeroVideo(
                  enabled: animate && !MediaQuery.disableAnimationsOf(context),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.background.withValues(alpha: .96),
                        AppColors.background.withValues(alpha: .82),
                        AppColors.background.withValues(alpha: .28),
                      ],
                      stops: const [0, .5, 1],
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: ((viewportHeight ?? 700) * .45).clamp(280, 350),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            AppIcons.flower,
                            size: 14,
                            color: AppColors.amber,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'FOR YOUR BEAUTIFULLY EVER AFTER',
                              style: const TextStyle(
                                fontSize: 9,
                                height: 1.5,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.amberInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: 'Plan your dream\n'),
                            TextSpan(
                              text: 'events.\n',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: AppColors.amberDark,
                              ),
                            ),
                            TextSpan(
                              text: 'All in one place.',
                              style: TextStyle(
                                fontSize: 28,
                                fontStyle: FontStyle.italic,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        style: AppTypography.display.copyWith(
                          fontSize: 36,
                          height: 1.12,
                          letterSpacing: -1.1,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'The people, places and little details for a celebration that feels like you.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.65,
                          color: AppColors.homeText,
                        ),
                      ),
                      const SizedBox(height: 22),
                      LayoutBuilder(
                        builder: (context, bounds) {
                          final stacked =
                              bounds.maxWidth < 280 ||
                              MediaQuery.textScalerOf(context).scale(12) > 18;
                          final buttons = [
                            _AmberButton(
                              label: 'Explore vendors',
                              onPressed: onExplore,
                            ),
                            OutlinedButton(
                              onPressed: onVenue ?? onExplore,
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.surface.withValues(
                                  alpha: .9,
                                ),
                                foregroundColor: AppColors.homeText,
                                minimumSize: const Size(44, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Find a venue',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ];
                          return stacked
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    buttons[0],
                                    const SizedBox(height: 10),
                                    buttons[1],
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(child: buttons[0]),
                                    const SizedBox(width: 10),
                                    Expanded(child: buttons[1]),
                                  ],
                                );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          key: const ValueKey('home-search-panel'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.homeBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: .045),
                blurRadius: 24,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Find your perfect match',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading,
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, bounds) {
                  final slots = [
                    _SearchSlot(
                      label: 'LOOKING FOR',
                      icon: AppIcons.search,
                      child: categoryPicker ?? const Text('All categories'),
                    ),
                    _SearchSlot(
                      label: 'CELEBRATING IN',
                      icon: AppIcons.location,
                      child: locationPicker ?? const Text('All locations'),
                    ),
                  ];
                  return MediaQuery.textScalerOf(context).scale(12) > 18
                      ? Column(
                          children: [
                            slots[0],
                            const SizedBox(height: 10),
                            slots[1],
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: slots[0]),
                            const SizedBox(width: 10),
                            Expanded(child: slots[1]),
                          ],
                        );
                },
              ),
              const SizedBox(height: 12),
              _AmberButton(
              label: 'Let’s find it',
                onPressed: onSearch ?? onExplore,
                search: true,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SearchSlot extends StatelessWidget {
  const _SearchSlot({
    required this.label,
    required this.icon,
    required this.child,
  });
  final String label;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 64),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.amber),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 8,
                  height: 1.5,
                  letterSpacing: .65,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 3),
              child,
            ],
          ),
        ),
      ],
    ),
  );
}

class _AmberButton extends StatelessWidget {
  const _AmberButton({
    required this.label,
    required this.onPressed,
    this.search = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool search;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.amber, AppColors.amberDark],
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.surface,
        shadowColor: Colors.transparent,
        minimumSize: const Size(44, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Icon(search ? AppIcons.search : AppIcons.arrow, size: 15),
        ],
      ),
    ),
  );
}

class _HeroVideo extends StatefulWidget {
  const _HeroVideo({required this.enabled});
  final bool enabled;
  @override
  State<_HeroVideo> createState() => _HeroVideoState();
}

class _HeroVideoState extends State<_HeroVideo> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) _start();
  }

  @override
  void didUpdateWidget(covariant _HeroVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled == oldWidget.enabled) return;
    if (widget.enabled) {
      if (_controller == null) {
        _start();
      } else {
        _controller!.play();
      }
    } else {
      _controller?.pause();
    }
  }

  Future<void> _start() async {
    final controller = VideoPlayerController.asset(AppAssets.heroVideo);
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      await controller.setVolume(0);
      await controller.setLooping(true);
      if (widget.enabled) await controller.play();
      if (mounted) setState(() {});
    } catch (_) {
      /* Original-video poster remains visible if playback is unavailable. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.enabled) {
      _controller?.play();
    } else {
      _controller?.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return ClipRect(
      child: Opacity(
        opacity: .65,
        child: Transform.scale(
          scale: 1.05,
          child: controller != null && controller.value.isInitialized
              ? FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: controller.value.size.width,
                    height: controller.value.size.height,
                    child: VideoPlayer(controller),
                  ),
                )
              : Image.asset(
                  AppAssets.heroPoster,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
        ),
      ),
    );
  }
}
