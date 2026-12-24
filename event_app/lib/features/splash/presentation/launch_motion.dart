import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class LaunchEmblem extends StatelessWidget {
  const LaunchEmblem({
    super.key,
    required this.animation,
    required this.size,
    required this.lift,
  });

  final Animation<double> animation;
  final double size, lift;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final progress = animation.value;
      final arrival = Curves.easeInOutCubic.transform(
        (progress / .58).clamp(0.0, 1.0),
      );
      final settle = math.sin(progress * math.pi) * .065;
      final shimmer = math.sin(progress * math.pi);
      return Transform.translate(
        offset: Offset(0, lift * (1 - arrival)),
        child: Transform.scale(
          scale: .94 + .06 * arrival + settle,
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _EmblemRings(progress)),
                ),
                Container(
                  width: size * .66,
                  height: size * .66,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * .19),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(
                          alpha: .1 + shimmer * .07,
                        ),
                        blurRadius: 24 + shimmer * 12,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(size * .19),
                    child: ShaderMask(
                      blendMode: BlendMode.srcATop,
                      shaderCallback: (bounds) => LinearGradient(
                        begin: Alignment(-4 + progress * 8, -1),
                        end: Alignment(-2 + progress * 8, 1),
                        colors: [
                          Colors.transparent,
                          Colors.white.withValues(alpha: shimmer * .45),
                          Colors.transparent,
                        ],
                        stops: const [.2, .5, .8],
                      ).createShader(bounds),
                      child: Image.asset(
                        AppAssets.launchIcon,
                        cacheWidth: 432,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _EmblemRings extends CustomPainter {
  const _EmblemRings(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .49;
    final reveal = Curves.easeOutCubic.transform(
      ((progress - .04) / .7).clamp(0.0, 1.0),
    );
    final bloom = math.sin(progress * math.pi);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.rating.withValues(alpha: reveal * .6);
    canvas.drawCircle(
      center,
      radius * (.68 + progress * .65),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.primary.withValues(alpha: bloom * .18),
    );
    canvas.drawCircle(
      center,
      radius * .85,
      Paint()..color = AppColors.blush.withValues(alpha: reveal * .45),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + progress * math.pi * 1.6,
      math.pi * 2 * reveal,
      false,
      line,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 1.13),
      math.pi / 2 - progress * math.pi * 1.8,
      math.pi * 1.2 * reveal,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = AppColors.rating.withValues(alpha: reveal * .25),
    );
    for (var index = 0; index < 8; index++) {
      final angle = index * math.pi / 4 - progress * .6;
      final distance = radius * (1 + progress * .35);
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      final sparkle = 2.5 * bloom;
      canvas.drawPath(
        Path()
          ..moveTo(point.dx, point.dy - sparkle * 1.8)
          ..lineTo(point.dx + sparkle, point.dy)
          ..lineTo(point.dx, point.dy + sparkle * 1.8)
          ..lineTo(point.dx - sparkle, point.dy)
          ..close(),
        Paint()..color = AppColors.rating.withValues(alpha: bloom * .8),
      );
    }
  }

  @override
  bool shouldRepaint(_EmblemRings oldDelegate) =>
      progress != oldDelegate.progress;
}

class LaunchAtmosphere extends StatelessWidget {
  const LaunchAtmosphere({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _AtmospherePainter(animation));
}

class _AtmospherePainter extends CustomPainter {
  _AtmospherePainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = Curves.easeInOut.transform(animation.value);
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = AppColors.rating.withValues(alpha: .15);
    canvas.drawCircle(
      Offset(size.width - 10 + progress * 22, 40 - progress * 20),
      210,
      orbit,
    );
    canvas.drawCircle(
      Offset(10 - progress * 25, size.height - 20 + progress * 15),
      230,
      orbit,
    );
    for (var index = 0; index < 5; index++) {
      final x = size.width * (.12 + index * .19);
      final y = size.height * (.17 + index * .14) - progress * 32;
      canvas.drawCircle(
        Offset(x, y),
        index.isEven ? 2 : 1.3,
        Paint()
          ..color = AppColors.rating.withValues(
            alpha: math.sin(animation.value * math.pi) * .3,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_AtmospherePainter oldDelegate) =>
      animation != oldDelegate.animation;
}
