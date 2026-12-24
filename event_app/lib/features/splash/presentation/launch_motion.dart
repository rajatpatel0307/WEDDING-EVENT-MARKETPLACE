import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import 'launch_palette.dart';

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
      final arrival = Curves.easeOutCubic.transform(
        (progress / .65).clamp(0.0, 1.0),
      );
      final shimmer = math.sin(progress * math.pi);
      return Transform.translate(
        offset: Offset(0, lift * (1 - arrival)),
        child: Transform.rotate(
          angle: -.055 * (1 - arrival),
          child: Transform.scale(
            scale: .94 + .06 * arrival + shimmer * .025,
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
                    width: size * .76,
                    height: size * .76,
                    padding: EdgeInsets.all(size * .035),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(size * .24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          LaunchPalette.ivory.withValues(alpha: .23),
                          LaunchPalette.rose.withValues(alpha: .06),
                          LaunchPalette.ivory.withValues(alpha: .12),
                        ],
                      ),
                      border: Border.all(
                        color: LaunchPalette.ivory.withValues(alpha: .25),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .22),
                          blurRadius: 24,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(size * .205),
                      child: ShaderMask(
                        blendMode: BlendMode.srcATop,
                        shaderCallback: (bounds) => LinearGradient(
                          begin: Alignment(-4 + progress * 8, -1),
                          end: Alignment(-2 + progress * 8, 1),
                          colors: [
                            Colors.transparent,
                            Colors.white.withValues(alpha: shimmer * .42),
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
    final radius = size.shortestSide * .51;
    final reveal = Curves.easeOutCubic.transform(
      ((progress - .02) / .7).clamp(0.0, 1.0),
    );
    final bloom = math.sin(progress * math.pi);
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius * 1.1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            LaunchPalette.rose.withValues(alpha: .12 + bloom * .08),
            LaunchPalette.rose.withValues(alpha: .025),
            Colors.transparent,
          ],
          stops: const [0, .65, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.1)),
    );
    canvas.drawCircle(
      center,
      radius * (.8 + progress * .45),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = LaunchPalette.rose.withValues(alpha: bloom * .2),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = LaunchPalette.ivory.withValues(alpha: reveal * .12),
    );
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4
      ..shader = SweepGradient(
        colors: [
          LaunchPalette.gold.withValues(alpha: .05),
          LaunchPalette.gold.withValues(alpha: .9),
          LaunchPalette.rose.withValues(alpha: .12),
        ],
      ).createShader(bounds);
    canvas.drawArc(
      bounds,
      -.8 + progress * math.pi * .8,
      math.pi * 1.35 * reveal,
      false,
      orbit,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 1.12),
      2.4 - progress * .6,
      math.pi * .6 * reveal,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7
        ..color = LaunchPalette.gold.withValues(alpha: .22 * reveal),
    );
    final angle = -.8 + progress * math.pi * .8;
    canvas.drawCircle(
      center + Offset(math.cos(angle), math.sin(angle)) * radius,
      2.5 * reveal,
      Paint()..color = LaunchPalette.gold,
    );
    for (var index = 0; index < 4; index++) {
      final angle = index * math.pi / 2 + progress * .3;
      final point =
          center +
          Offset(math.cos(angle), math.sin(angle)) *
              radius *
              (1.1 + progress * .15);
      canvas.drawCircle(
        point,
        1.5,
        Paint()..color = LaunchPalette.ivory.withValues(alpha: bloom * .6),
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

  void _glow(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final progress = Curves.easeOutCubic.transform(animation.value);
    final spread = math.min(size.width, 560.0);
    _glow(
      canvas,
      Offset(size.width * (.08 + progress * .06), size.height * .2),
      spread * .95,
      LaunchPalette.glow.withValues(alpha: .68),
    );
    _glow(
      canvas,
      Offset(size.width * .95, size.height * (.7 - progress * .03)),
      spread * .9,
      const Color(0xFF9B6054).withValues(alpha: .2),
    );
    _glow(
      canvas,
      Offset(size.width * .5, size.height * .43),
      spread * .54,
      LaunchPalette.rose.withValues(alpha: .055),
    );
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .65
      ..color = LaunchPalette.gold.withValues(alpha: .1);
    canvas.drawCircle(
      Offset(size.width + 55, size.height * .13 - progress * 14),
      spread * .65,
      orbit,
    );
    canvas.drawCircle(
      Offset(-80, size.height * .88 + progress * 12),
      spread * .8,
      orbit,
    );
    for (var index = 0; index < 5; index++) {
      final point = Offset(
        size.width * (.11 + index * .19),
        size.height * (.15 + index * .17) - progress * 18,
      );
      canvas.drawCircle(
        point,
        index.isEven ? 1.4 : .9,
        Paint()
          ..color = LaunchPalette.gold.withValues(
            alpha: .1 + math.sin(animation.value * math.pi) * .15,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_AtmospherePainter oldDelegate) =>
      animation != oldDelegate.animation;
}
