import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'package:postpop/game/postpop_playfield.dart';
import 'package:postpop/game/presentation.dart';
import 'package:postpop/rules/object_color.dart';
import 'package:postpop/shell/postpop_colors.dart';

/// Timeline of the splash intro, as fractions of [SplashArt.introDuration].
abstract final class SplashBeats {
  /// The three native-splash dots breathe, then two more colors pop in.
  static const double dotsEnd = 0.2;

  /// The dots give way to parcels that drop into a tower.
  static const double weaveStart = 0.16;
  static const double weaveEnd = 0.56;

  /// Flash, shockwave and confetti when the knot closes.
  static const double impact = 0.5;

  /// The letters drop in one by one.
  static const double lettersStart = 0.5;
  static const double lettersEnd = 0.82;

  /// Light sweep across the word and the tagline.
  static const double shineStart = 0.78;
}

abstract final class SplashArt {
  static const Duration introDuration = Duration(milliseconds: 2500);

  /// Ribbon and dot colors: the five sorting colors, in the order of the
  /// native splash (red, blue, yellow first).
  static const List<Color> ribbons = PostPopColors.sorting;

  /// Where the native splash draws its three dots, as offsets from the
  /// center in units of the shortest side. The intro starts from here so
  /// the hand-off from the native splash has no jump.
  static const double nativeDotGap = 0.115;
  static const double nativeDotRadius = 0.045;
}

double _seg(double t, double a, double b) {
  if (t <= a) {
    return 0;
  }
  if (t >= b) {
    return 1;
  }
  return (t - a) / (b - a);
}

double _easeOut(double x) => 1 - math.pow(1 - x, 3).toDouble();
double _easeInOut(double x) =>
    x < 0.5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3).toDouble() / 2;

/// Back-out overshoot for pops.
double _backOut(double x) {
  const double c1 = 1.70158;
  const double c3 = c1 + 1;
  return 1 + c3 * math.pow(x - 1, 3) + c1 * math.pow(x - 1, 2);
}

/// Paints the splash: glow, rays, the parcels stacking up, the
/// shockwave and the confetti. Text is laid out by the screen on top.
///
/// [t] is intro progress 0..1. [loop] is a 0..1 ambient phase that keeps
/// the knot alive after the intro. [lift] is 0 while centered and 1 when the
/// knot has moved up to make room for a permission card.
class SplashPainter extends CustomPainter {
  SplashPainter({
    required this.t,
    required this.loop,
    required this.lift,
    required this.exit,
  });

  final double t;
  final double loop;
  final double lift;
  final double exit;

  static final List<_Particle> _particles = _Particle.burst(90);

  /// Center of the knot for a canvas of [size].
  static Offset knotCenter(Size size, double lift) {
    return Offset(size.width / 2, size.height * (0.5 - 0.26 * lift));
  }

  static double unit(Size size) => math.min(size.width, size.height);

  @override
  void paint(Canvas canvas, Size size) {
    final double u = unit(size);
    final Offset c = knotCenter(size, lift);
    final double scale = 1 - 0.28 * lift + 0.6 * _easeInOut(exit);

    _paintBackground(canvas, size, c, u);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    canvas.translate(-c.dx, -c.dy);

    final double weave = _easeInOut(
      _seg(t, SplashBeats.weaveStart, SplashBeats.weaveEnd),
    );
    _paintRibbons(canvas, c, u, weave);
    final double hollow = _easeOut(_seg(t, SplashBeats.weaveEnd - 0.1, 0.8));
    if (hollow > 0) {
      canvas.drawCircle(
        c,
        u * 0.27,
        Paint()
          ..shader = ui.Gradient.radial(
            c,
            u * 0.27,
            <Color>[
              PostPopColors.inkDeep.withValues(alpha: 0.85 * hollow),
              PostPopColors.inkDeep.withValues(alpha: 0.6 * hollow),
              PostPopColors.inkDeep.withValues(alpha: 0),
            ],
            const <double>[0, 0.75, 1],
          ),
      );
    }
    _paintDots(canvas, c, u, weave);
    _paintShockwave(canvas, c, u);
    canvas.restore();

    _paintConfetti(canvas, c, u);

    if (exit > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = PostPopColors.inkDeep.withValues(alpha: _easeInOut(exit)),
      );
    }
  }

  void _paintBackground(Canvas canvas, Size size, Offset c, double u) {
    canvas.drawRect(Offset.zero & size, Paint()..color = PostPopColors.inkDeep);
    final double glow = _easeOut(_seg(t, 0.1, SplashBeats.impact + 0.08));
    final double pulse = 0.5 + 0.5 * math.sin(loop * 2 * math.pi);
    final double radius = u * (0.35 + 0.45 * glow + 0.04 * pulse);
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          radius,
          <Color>[
            PostPopColors.surfaceHigh.withValues(alpha: 0.85 * glow),
            PostPopColors.surface.withValues(alpha: 0.35 * glow),
            PostPopColors.inkDeep.withValues(alpha: 0),
          ],
          const <double>[0, 0.45, 1],
        ),
    );

    // Slow sun rays in the sorting colors, once the knot has closed.
    final double rays = _seg(t, SplashBeats.impact, 0.9);
    if (rays <= 0) {
      return;
    }
    const int count = 10;
    final double spin = loop * 2 * math.pi / 5 + t * 0.6;
    final double reach = u * 1.1;
    for (var i = 0; i < count; i++) {
      final double a = spin + i * 2 * math.pi / count;
      final Path ray = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(
          c.dx + reach * math.cos(a - 0.07),
          c.dy + reach * math.sin(a - 0.07),
        )
        ..lineTo(
          c.dx + reach * math.cos(a + 0.07),
          c.dy + reach * math.sin(a + 0.07),
        )
        ..close();
      final Color color = SplashArt.ribbons[i % 5];
      canvas.drawPath(
        ray,
        Paint()
          ..shader = ui.Gradient.radial(c, reach, <Color>[
            color.withValues(alpha: 0.16 * rays),
            color.withValues(alpha: 0),
          ]),
      );
    }
  }

  /// Five parcels drop in, one after another, into a little tower.
  void _paintRibbons(Canvas canvas, Offset c, double u, double weave) {
    final double h = u * 0.085;
    final double bottom = c.dy - u * 0.1;
    for (var i = 0; i < ObjectColor.values.length; i++) {
      final double start = i / ObjectColor.values.length * 0.74;
      final double k = _seg(weave, start, start + 0.26);
      if (k <= 0) {
        continue;
      }
      final double width = u * (0.42 - i * 0.035);
      final double restY = bottom - (i + 1) * h;
      final double fromY = c.dy - u * 0.75;
      final double y = fromY + (restY - fromY) * k * k;
      final double wobble = (1 - k) * math.sin(i * 1.7) * u * 0.08;
      ParcelArt.draw(
        canvas,
        Rect.fromLTWH(c.dx - width / 2 + wobble, y, width, h),
        ObjectShape.envelope,
        ObjectColor.values[i],
        ObjectKind.normal,
      );
    }
  }

  /// The three native-splash dots, until the parcels take over.
  void _paintDots(Canvas canvas, Offset c, double u, double weave) {
    final double fade =
        1 -
        _easeOut(
          _seg(t, SplashBeats.dotsEnd - 0.06, SplashBeats.weaveStart + 0.08),
        );
    if (fade <= 0) {
      return;
    }
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        c + Offset((i - 1) * SplashArt.nativeDotGap * u, 0),
        SplashArt.nativeDotRadius * u,
        Paint()..color = SplashArt.ribbons[i].withValues(alpha: fade),
      );
    }
  }

  void _paintShockwave(Canvas canvas, Offset c, double u) {
    final double w = _seg(t, SplashBeats.impact, SplashBeats.impact + 0.22);
    if (w <= 0 || w >= 1) {
      return;
    }
    final double e = _easeOut(w);
    canvas.drawCircle(
      c,
      u * (0.08 + 0.75 * e),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.05 * (1 - e)
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.75 * (1 - e)),
    );
    // Flash at the moment the knot closes.
    final double flash =
        1 - _seg(t, SplashBeats.impact, SplashBeats.impact + 0.1);
    canvas.drawCircle(
      c,
      u * 0.55,
      Paint()
        ..shader = ui.Gradient.radial(c, u * 0.55, <Color>[
          const Color(0xFFFFF8EC).withValues(alpha: 0.7 * flash),
          const Color(0xFFFFF8EC).withValues(alpha: 0),
        ]),
    );
  }

  void _paintConfetti(Canvas canvas, Offset c, double u) {
    final double k = _seg(t, SplashBeats.impact, 1);
    if (k <= 0 || k >= 1) {
      return;
    }
    final double time = k * 1.25;
    for (final _Particle p in _particles) {
      final double x = p.vx * time;
      final double y = p.vy * time + 0.55 * time * time;
      final Offset at = c + Offset(x, y) * u;
      final double fade = 1 - _easeInOut(k);
      final Paint paint = Paint()..color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(p.spin * time * 6);
      final double s = p.size * u;
      if (p.round) {
        canvas.drawCircle(Offset.zero, s * 0.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.5),
            Radius.circular(s * 0.15),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(SplashPainter old) =>
      old.t != t || old.loop != loop || old.lift != lift || old.exit != exit;
}

class _Particle {
  const _Particle({
    required this.vx,
    required this.vy,
    required this.size,
    required this.spin,
    required this.color,
    required this.round,
  });

  final double vx;
  final double vy;
  final double size;
  final double spin;
  final Color color;
  final bool round;

  /// A fixed, seeded burst so every launch looks the same and tests are
  /// stable.
  static List<_Particle> burst(int count) {
    final math.Random random = math.Random(7);
    final List<Color> colors = <Color>[
      ...SplashArt.ribbons,
      PostPopColors.gold,
      PostPopColors.cream,
    ];
    return <_Particle>[
      for (var i = 0; i < count; i++)
        () {
          final double a = random.nextDouble() * 2 * math.pi;
          final double v = 0.35 + random.nextDouble() * 0.75;
          return _Particle(
            vx: math.cos(a) * v,
            vy: math.sin(a) * v - 0.25,
            size: 0.012 + random.nextDouble() * 0.018,
            spin: random.nextDouble() * 2 - 1,
            color: colors[i % colors.length],
            round: random.nextBool(),
          );
        }(),
    ];
  }
}

/// Easing helpers shared with the splash screen's text layer.
abstract final class SplashEase {
  static double seg(double t, double a, double b) => _seg(t, a, b);
  static double out(double x) => _easeOut(x);
  static double inOut(double x) => _easeInOut(x);
  static double back(double x) => _backOut(x);
}
