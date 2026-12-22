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
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.hardEdge,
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
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.background.withValues(alpha: .05),
                Colors.black.withValues(alpha: .03),
                AppColors.background,
              ],
              stops: const [0, .5, 1],
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 2.5,
              colors: [
                AppColors.amberInk.withValues(alpha: .2),
                Colors.transparent,
                AppColors.background.withValues(alpha: .9),
              ],
              stops: const [0, .55, 1],
            ),
          ),
        ),
      ),
      ConstrainedBox(
        constraints: BoxConstraints(
          // Fit above the shell's bottom navigation and device safe areas.
          minHeight: viewportHeight ?? MediaQuery.sizeOf(context).height * .85,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.sizeOf(context).height * .165,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.25,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: .85),
                        borderRadius: AppRadius.pill,
                        border: Border.all(
                          color: AppColors.amberBorder.withValues(alpha: .9),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            AppIcons.flower,
                            size: 14,
                            color: AppColors.amber,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              'FOR YOUR BEAUTIFULLY EVER AFTER',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    fontSize: 11,
                                    letterSpacing: 2.42,
                                    color: AppColors.amberInk,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17.5),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Plan your dream\n'),
                          TextSpan(
                            text: 'events.\n',
                            style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              color: AppColors.amberDark,
                            ),
                          ),
                          TextSpan(
                            text: 'All in one place.',
                            style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(color: AppColors.stoneInk),
                    ),
                    const SizedBox(height: 14),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Discover venues, fine caterers, floral decorators, and bespoke wedding cinematographers for a celebration that echoes your timeless story.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.stoneInk,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.65,
                          letterSpacing: .1,
                          shadows: [
                            Shadow(color: Color(0xE6FFFDFA), blurRadius: 6),
                            Shadow(
                              color: Color(0xCCFFFDFA),
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24.5),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AmberButton(
                            label: 'Explore vendors',
                            onPressed: onExplore,
                          ),
                          const SizedBox(height: 10.5),
                          OutlinedButton(
                            onPressed: onVenue ?? onExplore,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface.withValues(
                                alpha: .85,
                              ),
                              foregroundColor: AppColors.stoneText,
                              side: const BorderSide(
                                color: AppColors.stoneBorder,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Find a venue'),
                                SizedBox(width: 7),
                                Icon(AppIcons.arrow, size: 16),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 28, bottom: 24),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: .9),
                    borderRadius: AppRadius.photo,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .6),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66D6D3D1),
                        blurRadius: 25,
                        offset: Offset(0, 20),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SearchSlot(
                        label: 'YOUR WEDDING WISH LIST',
                        icon: AppIcons.search,
                        child: categoryPicker ?? const Text('All categories'),
                      ),
                      const SizedBox(height: 7),
                      _SearchSlot(
                        label: 'WHERE’S THE CELEBRATION?',
                        icon: AppIcons.location,
                        child: locationPicker ?? const Text('All locations'),
                      ),
                      const SizedBox(height: 7),
                      _AmberButton(
                        label: 'Let’s find it',
                        onPressed: onSearch ?? onExplore,
                        search: true,
                        pill: false,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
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
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8.75),
    decoration: BoxDecoration(
      color: AppColors.stoneSurface.withValues(alpha: .9),
      borderRadius: AppRadius.card,
      border: Border.all(color: AppColors.stoneBorder.withValues(alpha: .8)),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.amber),
        const SizedBox(width: 10.5),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.6,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .5,
                ),
              ),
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
    this.pill = true,
  });
  final String label;
  final VoidCallback onPressed;
  final bool search, pill;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.amber, AppColors.amberDark],
      ),
      borderRadius: pill ? AppRadius.pill : AppRadius.card,
    ),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: pill ? AppRadius.pill : AppRadius.card,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label),
          const SizedBox(width: 7),
          Icon(search ? AppIcons.search : AppIcons.arrow, size: 16),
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
