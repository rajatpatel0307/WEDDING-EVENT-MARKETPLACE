import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/providers/bootstrap_provider.dart';
import 'launch_motion.dart';
import 'launch_palette.dart';

final launchExperienceEnabledProvider = Provider<bool>((ref) => true);

/// Keeps startup motion independent of routing so deep links can load beneath it.
class LaunchExperience extends ConsumerStatefulWidget {
  const LaunchExperience({super.key, required this.child, this.onComplete});

  final Widget child;
  final VoidCallback? onComplete;

  @override
  ConsumerState<LaunchExperience> createState() => _LaunchExperienceState();
}

class _LaunchExperienceState extends ConsumerState<LaunchExperience>
    with TickerProviderStateMixin {
  late final _intro =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _dismissWhenReady();
      });
  late final _exit =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 120),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _finished = true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onComplete?.call();
          });
        }
      });
  bool _started = false;
  bool _finished = false;
  bool _reducedMotion = false;
  bool _nativeReady = false;
  static const _launchChannel = MethodChannel('marrynest/launch');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startWhenVisible();
      });
    } else if (_reducedMotion && _nativeReady && !_finished) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _intro.value = 1;
        _dismissWhenReady();
      });
    }
  }

  Future<void> _startWhenVisible() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _launchChannel
            .invokeMethod<void>('waitForFirstDisplay')
            .timeout(const Duration(milliseconds: 500));
      } on TimeoutException {
        // A missed native callback must not leave the opening screen stuck.
      } on MissingPluginException {
        // Widget tests and engines without a native launch overlay start now.
      } on PlatformException {
        // A recreated activity can finish its launch without the old overlay.
      }
    }
    if (!mounted || _finished) return;
    _nativeReady = true;
    if (_reducedMotion) {
      _intro.value = 1;
      _dismissWhenReady();
    } else {
      _intro.forward();
    }
  }

  void _dismissWhenReady() {
    if (!mounted ||
        _finished ||
        !_intro.isCompleted ||
        ref.read(bootstrapProvider).isLoading) {
      return;
    }
    // Errors are handled by the routed splash screen, including its retry action.
    if (_reducedMotion) {
      _exit.value = 1;
    } else if (!_exit.isAnimating) {
      _exit.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(bootstrapProvider, (_, next) {
      if (!next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _dismissWhenReady();
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    });
    final theme = Theme.of(context);
    final darkSurface = theme.brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: darkSurface
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: darkSurface ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: theme.scaffoldBackgroundColor,
        systemNavigationBarIconBrightness: darkSurface
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: !_finished,
            child: ExcludeSemantics(
              excluding: !_finished,
              child: IgnorePointer(
                ignoring: !_finished,
                child: FadeTransition(opacity: _exit, child: widget.child),
              ),
            ),
          ),
          if (!_finished)
            Positioned.fill(
              child: FadeTransition(
                opacity: ReverseAnimation(_exit),
                child: LaunchBrand(animation: _intro),
              ),
            ),
        ],
      ),
    );
  }
}

/// A finite reveal using local artwork and lightweight gradients.
class LaunchBrand extends StatelessWidget {
  const LaunchBrand({super.key, required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: LaunchPalette.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: Material(
      color: LaunchPalette.background,
      child: Semantics(
        label: 'MarryNest. Preparing your celebration.',
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(child: LaunchAtmosphere(animation: animation)),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final compact = bounds.maxHeight < 600;
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: bounds.maxHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 28,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              LaunchEmblem(
                                animation: animation,
                                size: compact ? 120 : 184,
                                lift: compact ? 0 : 52,
                              ),
                              SizedBox(height: compact ? 18 : 32),
                              _Reveal(
                                animation: animation,
                                begin: .12,
                                end: .6,
                                child: const Text(
                                  'FOR YOUR BEAUTIFULLY EVER AFTER',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 8,
                                    letterSpacing: 1.7,
                                    height: 1.7,
                                    fontWeight: FontWeight.w500,
                                    color: LaunchPalette.gold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _Reveal(
                                animation: animation,
                                begin: .2,
                                end: .72,
                                child: Text.rich(
                                  const TextSpan(
                                    children: [
                                      TextSpan(text: 'Marry'),
                                      TextSpan(
                                        text: 'Nest',
                                        style: TextStyle(
                                          color: LaunchPalette.rose,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                  // The logotype has its own semantic brand announcement.
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: compact ? 36 : 46,
                                    fontWeight: FontWeight.w600,
                                    height: 1.15,
                                    letterSpacing: -2,
                                    color: LaunchPalette.ivory,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _Reveal(
                                animation: animation,
                                begin: .32,
                                end: .82,
                                child: const Text(
                                  'Your moments. Beautifully together.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 13,
                                    height: 1.7,
                                    color: LaunchPalette.muted,
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 22 : 34),
                              _Reveal(
                                animation: animation,
                                begin: .46,
                                end: 1,
                                child: const Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _LaunchPill(
                                      icon: AppIcons.calendar,
                                      label: 'Plan',
                                    ),
                                    _LaunchPill(
                                      icon: AppIcons.heart,
                                      label: 'Book',
                                    ),
                                    _LaunchPill(
                                      icon: AppIcons.flower,
                                      label: 'Celebrate',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _LaunchPill extends StatelessWidget {
  const _LaunchPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: LaunchPalette.ivory.withValues(alpha: .045),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: LaunchPalette.ivory.withValues(alpha: .12)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: LaunchPalette.rose),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 10,
            height: 1.2,
            color: LaunchPalette.ivory,
          ),
        ),
      ],
    ),
  );
}

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.animation,
    required this.begin,
    required this.end,
    required this.child,
  });
  final Animation<double> animation;
  final double begin, end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reveal = animation.drive(
      CurveTween(curve: Interval(begin, end, curve: Curves.easeOutCubic)),
    );
    return FadeTransition(
      opacity: reveal,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .08),
          end: Offset.zero,
        ).animate(reveal),
        child: child,
      ),
    );
  }
}
