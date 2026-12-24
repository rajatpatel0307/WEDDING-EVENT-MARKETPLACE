import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/providers/bootstrap_provider.dart';
import 'launch_motion.dart';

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
    return Stack(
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
    );
  }
}

/// A finite, local-asset-only reveal. It remains still when startup takes longer.
class LaunchBrand extends StatelessWidget {
  const LaunchBrand({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Material(
      color: AppColors.background,
      child: Semantics(
        label: 'MarryNest. Preparing your celebration.',
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -.15),
                      radius: .85,
                      colors: [Color(0xFFFFFDF9), AppColors.background],
                    ),
                  ),
                ),
              ),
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
                            horizontal: 32,
                            vertical: 28,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: compact
                                ? MainAxisAlignment.center
                                : MainAxisAlignment.start,
                            children: [
                              if (!compact)
                                SizedBox(height: bounds.maxHeight * .19),
                              LaunchEmblem(
                                animation: animation,
                                size: compact ? 112 : 164,
                                lift: compact
                                    ? 0
                                    : bounds.maxHeight * .31 - 110,
                              ),
                              SizedBox(height: compact ? 12 : 28),
                              _Reveal(
                                animation: animation,
                                begin: .28,
                                end: .72,
                                child: Text.rich(
                                  const TextSpan(
                                    children: [
                                      TextSpan(text: 'Marry'),
                                      TextSpan(
                                        text: 'Nest',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                  // This is the visual wordmark; the launch has
                                  // its own accessible brand announcement.
                                  textScaler: TextScaler.noScaling,
                                  style: AppTypography.display.copyWith(
                                    fontSize: compact ? 36 : 44,
                                    height: 1.15,
                                    letterSpacing: -1.8,
                                    color: AppColors.heading,
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 8 : 12),
                              _Reveal(
                                animation: animation,
                                begin: .42,
                                end: .84,
                                child: const Text(
                                  'A beautiful beginning.\nA celebration that feels like you.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 13,
                                    height: 1.8,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 16 : 36),
                              _Reveal(
                                animation: animation,
                                begin: .58,
                                end: 1,
                                child: const Column(
                                  children: [
                                    SizedBox(
                                      width: 52,
                                      child: Divider(
                                        color: AppColors.rating,
                                        thickness: 1,
                                      ),
                                    ),
                                    SizedBox(height: 18),
                                    Text(
                                      'PLAN  ·  BOOK  ·  CELEBRATE',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 2,
                                        height: 1.8,
                                        color: AppColors.eyebrow,
                                      ),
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
          begin: const Offset(0, .12),
          end: Offset.zero,
        ).animate(reveal),
        child: child,
      ),
    );
  }
}
