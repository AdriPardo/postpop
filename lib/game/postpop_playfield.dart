import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'package:postpop/game/playfield_palette.dart';
import 'package:postpop/game/presentation.dart';
import 'package:postpop/rules/adaptive_pace.dart';
import 'package:postpop/rules/object_color.dart';
import 'package:postpop/rules/round.dart';
import 'package:postpop/rules/round_event.dart';
import 'package:postpop/rules/round_snapshot.dart';

/// Short texts the playfield floats over the action. The shell passes
/// translated strings; the defaults are English.
class PlayfieldLabels {
  const PlayfieldLabels({
    this.perfect = 'PERFECT',
    this.fever = 'FEVER!',
    this.dodged = 'SAFE!',
    this.coin = '+1 coin',
    this.grow = 'BIGGER!',
    this.broken = 'BROKEN!',
  });

  final String perfect;
  final String fever;

  /// Shown when a fragile parcel lands safely.
  final String dodged;
  final String coin;

  /// Shown when a perfect streak makes the parcel grow back.
  final String grow;

  /// Shown when a fragile parcel breaks.
  final String broken;
}

/// Where things sit on screen for one canvas size. Pure numbers.
class StackLayout {
  StackLayout(this.width, this.height)
    : unit = math.min(width, height * 0.62),
      parcelHeight = math.min(width, height * 0.62) * 0.085;

  final double width;
  final double height;

  /// Pixels of one playfield width. Narrower than the canvas on wide screens.
  final double unit;
  final double parcelHeight;

  double get left => (width - unit) / 2;
  double get railY => height * 0.13;
  double get hangY => height * 0.3;

  /// Top of the dock before the camera scrolls.
  double get dockTop => height * 0.86;

  /// Highest the top of the tower may stand before the camera scrolls up.
  double get towerTopLimit => height * 0.6;

  double xOf(double fraction) => left + fraction * unit;

  /// World y of the top of floor [floors] (0 is the dock surface).
  double topOf(int floors) => dockTop - floors * parcelHeight;

  /// Scroll that keeps a tower of [floors] in view.
  double scrollFor(int floors) =>
      math.max(0, towerTopLimit - topOf(floors)).toDouble();
}

/// Flame playfield for one stacking round.
///
/// Drawing and the tap live here. Score, lives, and the tower live on
/// [round]. A long frame is clamped so one hitch cannot skip a landing.
class PostPopPlayfield extends FlameGame with TapCallbacks {
  /// Font for texts painted on the canvas. Null uses the platform font;
  /// screen previews set a bundled one.
  static String? fontFamily;

  PostPopPlayfield({
    Round? round,
    Presentation? presentation,
    PlayfieldLabels labels = const PlayfieldLabels(),
  }) : this._(round ?? Round(), presentation ?? Presentation.classic, labels);

  PostPopPlayfield._(this.round, this.presentation, this.labels)
    : style = PlayfieldStyle(presentation),
      hud = ValueNotifier<RoundSnapshot>(_capture(round));

  final Round round;
  final Presentation presentation;
  final PlayfieldStyle style;
  final PlayfieldLabels labels;

  /// Score, lives, and game over. The shell listens. The screen disposes it.
  final ValueNotifier<RoundSnapshot> hud;

  /// When true, a dashed line and a ghost show where to drop.
  bool guide = false;

  /// When true (the system asked to reduce motion), no shake and no pulse.
  bool reduceMotion = false;

  static const double _maxFrameStep = 0.05;

  double _clock = 0;
  double _scroll = 0;
  double _shake = 0;
  double _missUntil = 0;
  double _landedAt = -10;
  int _landedFloor = -1;
  final Set<int> _pointers = <int>{};

  double get clock => _clock;

  /// Pixels the camera has climbed.
  double get scroll => _scroll;

  StackLayout get layout =>
      StackLayout(hasLayout ? canvasSize.x : 0, hasLayout ? canvasSize.y : 0);

  bool get showMissFlash => _clock < _missUntil;

  double get shakeOffset {
    if (_shake <= 0 || reduceMotion) {
      return 0;
    }
    return math.sin(_clock * 46) * 7 * _shake;
  }

  /// 0 at rest, up to 1 right after a parcel lands on [floor].
  double landingBump(int floor) {
    if (floor != _landedFloor) {
      return 0;
    }
    final double age = _clock - _landedAt;
    if (age < 0 || age > 0.3) {
      return 0;
    }
    return math.sin(age / 0.3 * math.pi);
  }

  @override
  Color backgroundColor() => presentation.backgroundBottom;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder.anchor = Anchor.topLeft;
    world.add(_Sky());
    world.add(_Tower());
    world.add(_Crane());
    round.begin();
    _publish();
  }

  @override
  void update(double dt) {
    if (round.isPaused) {
      super.update(0);
      return;
    }
    final double step = dt > _maxFrameStep ? _maxFrameStep : dt;
    if (step > 0) {
      _clock += step;
      if (_shake > 0) {
        _shake = math.max(0, _shake - step * 3);
      }
      if (!round.isGameOver) {
        final int livesBefore = round.lives;
        final int serialBefore = round.eventSerial;
        final int unlockBefore = round.unlockSerial;
        final bool feverBefore = round.feverActive;
        final bool slowBefore = round.slowMotionActive;
        round.tick(step);
        if (round.eventSerial != serialBefore) {
          _onEvent(livesBefore);
        }
        if (round.eventSerial != serialBefore ||
            round.unlockSerial != unlockBefore ||
            round.feverActive != feverBefore ||
            round.slowMotionActive != slowBefore) {
          _publish();
        }
      }
      if (hasLayout) {
        final double target = layout.scrollFor(round.height);
        _scroll += (target - _scroll) * math.min(1, step * 6);
      }
    }
    super.update(step);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!_pointers.add(event.pointerId)) {
      return;
    }
    dropParcel();
  }

  @override
  void onTapUp(TapUpEvent event) => _pointers.remove(event.pointerId);

  @override
  void onTapCancel(TapCancelEvent event) => _pointers.remove(event.pointerId);

  /// Lets go of the hanging parcel. False when nothing was dropped.
  bool dropParcel() => round.drop();

  /// Pauses the round. False when it was not playing.
  bool pauseRound() {
    final bool paused = round.pause();
    if (paused) {
      _publish();
    }
    return paused;
  }

  bool resumeRound() {
    final bool resumed = round.resume();
    if (resumed) {
      _publish();
    }
    return resumed;
  }

  /// Starts a fresh round with the same look.
  void restart({PaceConfig? pace}) {
    round.restart(pace: pace);
    _scroll = 0;
    _shake = 0;
    _missUntil = 0;
    _landedFloor = -1;
    _pointers.clear();
    world.children.whereType<_Transient>().toList().forEach(
      (Component c) => c.removeFromParent(),
    );
    _publish();
  }

  /// Republishes the HUD after the shell changed the round directly.
  void syncHud() => _publish();

  void _onEvent(int livesBefore) {
    if (!hasLayout) {
      return;
    }
    final StackLayout l = layout;
    final piece = round.lastPiece;
    if (piece != null) {
      world.add(
        _Debris(
          piece: piece,
          shape: presentation.objectShape,
          start: Offset(
            l.xOf(piece.x),
            l.topOf(piece.floor) - l.parcelHeight / 2 + _scroll,
          ),
          size: Size(piece.width * l.unit, l.parcelHeight),
          shards: round.lastEvent == RoundEvent.broken,
        ),
      );
    }
    if (round.lives < livesBefore) {
      _missUntil = _clock + 0.32;
      _shake = 1;
      if (round.lastEvent == RoundEvent.broken ||
          (round.lastEvent == RoundEvent.gameOver &&
              round.lastEventKind == ObjectKind.fragile)) {
        _floatText(
          labels.broken,
          l.width / 2,
          l.topOf(round.height) + _scroll - l.parcelHeight,
          color: PlayfieldPalette.coral,
          size: 24,
        );
      }
      return;
    }
    if (round.lastEvent != RoundEvent.placed || round.tower.isEmpty) {
      return;
    }
    final Parcel top = round.tower.last;
    final int floor = round.height - 1;
    _landedFloor = floor;
    _landedAt = _clock;
    final double x = l.xOf(top.x + round.towerShift);
    final double y = l.topOf(round.height) + _scroll;
    if (round.lastEventPerfect) {
      world.add(
        _Ring(
          center: Offset(x, y + l.parcelHeight / 2),
          width: top.width * l.unit,
        ),
      );
      _floatText(
        round.perfectStreak > 1
            ? '${labels.perfect} x${round.perfectStreak}'
            : labels.perfect,
        x,
        y - 6,
        color: PlayfieldPalette.gold,
        size: 26,
      );
      world.add(
        _Burst(origin: Offset(x, y), color: PlayfieldPalette.gold, count: 14),
      );
    } else {
      _floatText(
        '+${round.lastPoints}',
        x,
        y - 4,
        color: PlayfieldPalette.cream,
        size: 20,
      );
    }
    if (round.lastEventGrew) {
      _floatText(
        labels.grow,
        x,
        y - 40,
        color: PlayfieldPalette.mint,
        size: 20,
      );
    }
    if (round.lastEventKind == ObjectKind.coin) {
      _floatText(
        labels.coin,
        x + 60,
        y - 20,
        color: PlayfieldPalette.gold,
        size: 18,
      );
    }
    if (round.lastEventKind == ObjectKind.fragile) {
      _floatText(
        labels.dodged,
        x - 50,
        y - 24,
        color: PlayfieldPalette.mist,
        size: 18,
      );
    }
    if (round.feverActive &&
        round.lastEventPerfect &&
        round.perfectStreak % round.config.feverEvery == 0) {
      _floatText(
        labels.fever,
        l.width / 2,
        l.height * 0.42,
        color: PlayfieldPalette.coral,
        size: 34,
      );
    }
  }

  void _floatText(
    String text,
    double x,
    double y, {
    required Color color,
    required double size,
  }) {
    world.add(
      _FloatingText(
        text: text,
        x: x,
        y: y,
        color: color,
        size: size,
        life: 0.9,
      ),
    );
  }

  void _publish() {
    hud.value = _capture(round);
  }

  static RoundSnapshot _capture(Round round) {
    final int? next = _nextMilestone(round);
    return RoundSnapshot(
      score: round.score,
      lives: round.lives,
      startingLives: round.config.startingLives,
      isGameOver: round.isGameOver,
      combo: round.combo,
      multiplier: round.multiplier,
      isPaused: round.isPaused,
      milestonesReached: round.milestonesReached,
      eventSerial: round.eventSerial,
      lastEvent: round.lastEvent,
      lastEventMilestone: round.lastEventMilestone,
      lastEventPerfect: round.lastEventPerfect,
      slowMotion: round.slowMotionActive,
      difficultyStep: round.difficultyStep,
      fever: round.feverActive,
      activeColors: round.activeColors,
      height: round.height,
      unlockSerial: round.unlockSerial,
      lastUnlock: round.lastUnlock,
      lastUnlockedKind: round.lastUnlockedKind,
      nextMilestone: next,
      lastUnlockKey: round.lastUnlockKey,
      lastUnlockAnnounced: round.lastUnlockAnnounced,
    );
  }

  static int? _nextMilestone(Round round) {
    int? best;
    for (final milestone in round.config.combos.milestones) {
      if (milestone.streak > round.combo &&
          (best == null || milestone.streak < best)) {
        best = milestone.streak;
      }
    }
    return best;
  }
}

/// Draws parcels. Shared by the playfield and the shop previews.
abstract final class ParcelArt {
  static final Paint _fill = Paint();
  static final Paint _line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Path _path = Path();

  /// The symbol that names a color without relying on hue.
  static void symbol(Canvas canvas, Offset c, double s, ObjectColor color) {
    final Paint paint = PlayfieldPaints.fill(color);
    final Path p = _path..reset();
    switch (color) {
      case ObjectColor.red:
        canvas.drawCircle(c, s * 0.5, paint);
        return;
      case ObjectColor.blue:
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s * 0.85, height: s * 0.85),
          paint,
        );
        return;
      case ObjectColor.yellow:
        p
          ..moveTo(c.dx, c.dy - s * 0.55)
          ..lineTo(c.dx + s * 0.55, c.dy + s * 0.42)
          ..lineTo(c.dx - s * 0.55, c.dy + s * 0.42)
          ..close();
      case ObjectColor.green:
        final double t = s * 0.2;
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s, height: t * 2),
          paint,
        );
        canvas.drawRect(
          Rect.fromCenter(center: c, width: t * 2, height: s),
          paint,
        );
        return;
      case ObjectColor.purple:
        _star(p, c, s * 0.6, 0.45);
    }
    canvas.drawPath(p, paint);
  }

  static void _star(Path p, Offset center, double r, double inner) {
    for (var i = 0; i < 10; i++) {
      final double a = -math.pi / 2 + i * math.pi / 5;
      final double radius = i.isEven ? r : r * inner;
      final Offset point = center + Offset(math.cos(a), math.sin(a)) * radius;
      if (i == 0) {
        p.moveTo(point.dx, point.dy);
      } else {
        p.lineTo(point.dx, point.dy);
      }
    }
    p.close();
  }

  /// Draws one parcel filling [rect].
  static void draw(
    Canvas canvas,
    Rect rect,
    ObjectShape shape,
    ObjectColor color,
    ObjectKind kind, {
    double clock = 0,
  }) {
    final double h = rect.height;
    final Radius r = Radius.circular(math.min(h * 0.18, rect.width * 0.2));
    final RRect body = RRect.fromRectAndRadius(rect, r);
    final Color main = switch (kind) {
      ObjectKind.golden => PlayfieldPalette.gold,
      ObjectKind.heavy => PlayfieldPalette.shade(color),
      _ => PlayfieldPalette.fill(color),
    };
    final Color dark = switch (kind) {
      ObjectKind.golden => const Color(0xFFC98A00),
      _ => PlayfieldPalette.shade(color),
    };
    canvas.drawRRect(body.shift(Offset(0, h * 0.1)), PlayfieldPaints.shadow);
    _fill.color = dark;
    canvas.drawRRect(body, _fill);
    _fill.color = main;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom - h * 0.12),
        r,
      ),
      _fill,
    );
    final Rect face = Rect.fromLTRB(
      rect.left,
      rect.top,
      rect.right,
      rect.bottom - h * 0.12,
    );
    canvas.save();
    canvas.clipRRect(body);
    _line
      ..color = dark
      ..strokeWidth = math.max(1.5, h * 0.06);
    switch (shape) {
      case ObjectShape.envelope:
        // The flap.
        final Path flap = _path..reset();
        flap
          ..moveTo(face.left, face.top)
          ..lineTo(face.center.dx, face.top + face.height * 0.62)
          ..lineTo(face.right, face.top);
        canvas.drawPath(flap, _line);
      case ObjectShape.box:
        // Packing tape down the middle.
        _fill.color = const Color(0x66FFF3D6);
        canvas.drawRect(
          Rect.fromCenter(
            center: face.center,
            width: math.min(face.width * 0.16, h * 0.7),
            height: face.height,
          ),
          _fill,
        );
      case ObjectShape.postcard:
        // A cream card with lines.
        _fill.color = PlayfieldPalette.cream;
        canvas.drawRect(face.deflate(h * 0.12), _fill);
        _line
          ..color = PlayfieldPalette.fill(color).withValues(alpha: 0.7)
          ..strokeWidth = math.max(1, h * 0.05);
        for (var i = 1; i <= 2; i++) {
          final double y = face.top + face.height * (0.25 + i * 0.22);
          canvas.drawLine(
            Offset(face.left + h * 0.3, y),
            Offset(face.right - h * 0.9, y),
            _line,
          );
        }
      case ObjectShape.stamp:
        // A perforated edge.
        _fill.color = PlayfieldPalette.cream;
        final double dot = h * 0.11;
        for (var x = face.left + dot; x < face.right; x += dot * 2.4) {
          canvas.drawCircle(Offset(x, face.top), dot, _fill);
          canvas.drawCircle(Offset(x, face.bottom), dot, _fill);
        }
      case ObjectShape.gift:
        // Ribbon and bow.
        _fill.color = PlayfieldPalette.gold;
        canvas.drawRect(
          Rect.fromCenter(
            center: face.center,
            width: h * 0.22,
            height: face.height,
          ),
          _fill,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: face.center,
            width: face.width,
            height: h * 0.2,
          ),
          _fill,
        );
    }
    // Gloss.
    canvas.drawRect(
      Rect.fromLTWH(face.left, face.top, face.width, face.height * 0.22),
      PlayfieldPaints.gloss,
    );
    canvas.restore();

    // A cream label with the color symbol, so color is never the only cue.
    final double label = h * 0.62;
    if (rect.width > label * 1.4) {
      final Rect tag = Rect.fromCenter(
        center: Offset(rect.right - label * 0.75, face.center.dy),
        width: label,
        height: label,
      );
      _fill.color = PlayfieldPalette.cream;
      canvas.drawRRect(
        RRect.fromRectAndRadius(tag, Radius.circular(label * 0.18)),
        _fill,
      );
      symbol(canvas, tag.center, label * 0.55, color);
    }
    final Offset badge = Offset(rect.left + h * 0.5, face.center.dy);
    switch (kind) {
      case ObjectKind.coin:
        canvas.drawCircle(badge, h * 0.3, _gold);
        canvas.drawCircle(badge, h * 0.3, _goldEdge);
        canvas.drawCircle(badge, h * 0.13, _goldEdge);
      case ObjectKind.golden:
        _star(_path..reset(), badge, h * 0.32, 0.45);
        _fill.color = PlayfieldPalette.cream;
        canvas.drawPath(_path, _fill);
      case ObjectKind.fragile:
        // A red wine glass: handle with care.
        _line
          ..color = PlayfieldPalette.coral
          ..strokeWidth = math.max(2, h * 0.08);
        final double s = h * 0.3;
        final Path glass = _path..reset();
        glass
          ..moveTo(badge.dx - s * 0.7, badge.dy - s)
          ..lineTo(badge.dx + s * 0.7, badge.dy - s)
          ..quadraticBezierTo(
            badge.dx + s * 0.6,
            badge.dy + s * 0.1,
            badge.dx,
            badge.dy + s * 0.15,
          )
          ..quadraticBezierTo(
            badge.dx - s * 0.6,
            badge.dy + s * 0.1,
            badge.dx - s * 0.7,
            badge.dy - s,
          );
        _fill.color = PlayfieldPalette.cream;
        canvas.drawPath(glass, _fill);
        canvas.drawPath(glass, _line);
        canvas.drawLine(
          Offset(badge.dx, badge.dy + s * 0.15),
          Offset(badge.dx, badge.dy + s),
          _line,
        );
        final double pulse = 0.5 + 0.5 * math.sin(clock * 10);
        _line
          ..color = PlayfieldPalette.coral.withValues(alpha: 0.3 + 0.5 * pulse)
          ..strokeWidth = 3;
        canvas.drawRRect(body.inflate(3), _line);
      case ObjectKind.heavy:
        // A weight with "KG".
        final double s = h * 0.32;
        final Path weight = _path..reset();
        weight
          ..moveTo(badge.dx - s * 0.6, badge.dy - s * 0.6)
          ..lineTo(badge.dx + s * 0.6, badge.dy - s * 0.6)
          ..lineTo(badge.dx + s, badge.dy + s * 0.8)
          ..lineTo(badge.dx - s, badge.dy + s * 0.8)
          ..close();
        _fill.color = const Color(0xFF2A2F45);
        canvas.drawPath(weight, _fill);
        _fill.color = PlayfieldPalette.cream;
        canvas.drawRect(
          Rect.fromCenter(
            center: badge + Offset(0, s * 0.1),
            width: s * 0.8,
            height: s * 0.18,
          ),
          _fill,
        );
      case ObjectKind.normal:
        break;
    }
  }

  /// A wooden pallet: three slats on two blocks.
  static void pallet(Canvas canvas, Rect rect) {
    final double h = rect.height;
    _fill.color = const Color(0xFF7A5232);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left + i * rect.width / 3 + 2,
          rect.top,
          rect.width / 3 - 4,
          h * 0.3,
        ),
        _fill,
      );
    }
    _fill.color = const Color(0xFFC08A55);
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + h * 0.3, rect.width, h * 0.3),
      _fill,
    );
    _fill.color = const Color(0xFF8E623D);
    for (final double fx in <double>[0.08, 0.46, 0.84]) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left + rect.width * fx,
          rect.top + h * 0.6,
          rect.width * 0.1,
          h * 0.4,
        ),
        _fill,
      );
    }
    _fill.color = const Color(0xFFC08A55);
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.bottom - h * 0.14, rect.width, h * 0.14),
      _fill,
    );
  }

  static final Paint _gold = Paint()..color = PlayfieldPalette.gold;
  static final Paint _goldEdge = Paint()
    ..color = const Color(0xFFC98A00)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
}

/// Sky gradient, city skyline, height marks, the dock, and the fever glow.
class _Sky extends Component with HasGameReference<PostPopPlayfield> {
  _Sky() : super(priority: 0);

  final Paint _gradient = Paint();
  final Paint _building = Paint();
  final Paint _window = Paint()..color = const Color(0x33FFE9A8);
  final Paint _glow = Paint();
  final Paint _mark = Paint()..color = const Color(0x40FFFFFF);
  final Map<int, TextPainter> _marks = <int, TextPainter>{};
  double _w = -1;
  double _h = -1;

  @override
  void render(Canvas canvas) {
    final PostPopPlayfield g = game;
    if (!g.hasLayout) {
      return;
    }
    final StackLayout l = g.layout;
    final double w = l.width;
    final double h = l.height;
    if (w != _w || h != _h) {
      _w = w;
      _h = h;
      _gradient.shader = ui.Gradient.linear(Offset.zero, Offset(0, h), <Color>[
        g.presentation.background,
        g.presentation.backgroundBottom,
      ]);
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _gradient);
    _drawMotif(canvas, w, h, g.scroll);
    // Skyline, slower than the tower so it feels far away.
    final double base = l.dockTop + g.scroll * 0.35 + l.parcelHeight * 0.6;
    _building.color = g.presentation.belt.withValues(alpha: 0.85);
    final math.Random r = math.Random(7);
    var x = 0.0;
    while (x < w) {
      final double bw = w * (0.08 + r.nextDouble() * 0.1);
      final double bh = h * (0.12 + r.nextDouble() * 0.22);
      canvas.drawRect(Rect.fromLTWH(x, base - bh, bw - 3, bh + h), _building);
      for (var wy = base - bh + 10; wy < base - 8; wy += 16) {
        for (var wx = x + 6; wx < x + bw - 12; wx += 12) {
          if (r.nextDouble() < 0.35) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 5, 7), _window);
          }
        }
      }
      x += bw;
    }
    // Height marks every 10 floors.
    for (var floor = 10; floor <= g.round.height + 20; floor += 10) {
      final double y = l.topOf(floor) + g.scroll;
      if (y < -20 || y > h) {
        continue;
      }
      canvas.drawRect(Rect.fromLTWH(0, y - 1, w * 0.06, 2), _mark);
      final TextPainter tp = _marks.putIfAbsent(
        floor,
        () => TextPainter(
          text: TextSpan(
            text: '$floor',
            style: TextStyle(
              fontFamily: PostPopPlayfield.fontFamily,
              color: const Color(0x88FFFFFF),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
      );
      tp.paint(canvas, Offset(6, y - tp.height - 2));
    }
    // The dock.
    final double dockY = l.dockTop + g.scroll;
    final double dockW = g.round.dockWidth * l.unit;
    final double dockX = l.xOf(0.5 + g.round.towerShift) + g.shakeOffset;
    canvas.drawRect(
      Rect.fromLTWH(0, dockY + l.parcelHeight * 0.9, w, h),
      g.style.belt,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(dockX, dockY + l.parcelHeight * 0.45),
          width: dockW + 16,
          height: l.parcelHeight * 0.9,
        ),
        const Radius.circular(8),
      ),
      g.style.rail,
    );
    for (var i = -2; i <= 2; i++) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(dockX + i * dockW / 5, dockY + l.parcelHeight * 0.45),
          width: 4,
          height: l.parcelHeight * 0.6,
        ),
        g.style.stripe,
      );
    }
    if (g.round.feverActive) {
      final double pulse = g.reduceMotion
          ? 0.5
          : 0.5 + 0.5 * math.sin(g.clock * 8);
      _glow.color = PlayfieldPalette.gold.withValues(
        alpha: 0.06 + 0.06 * pulse,
      );
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _glow);
    }
    if (g.showMissFlash) {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), PlayfieldPaints.miss);
    }
  }

  void _drawMotif(Canvas canvas, double w, double h, double scroll) {
    final Paint paint = game.style.motif;
    switch (game.presentation.backgroundMotif) {
      case BackgroundMotif.plain:
        return;
      case BackgroundMotif.stripes:
        final double offset = (scroll * 0.2) % 80;
        for (var y = -80.0 + offset; y < h; y += 80) {
          canvas.drawRect(Rect.fromLTWH(0, y, w, 18), paint);
        }
      case BackgroundMotif.dots:
        final double offset = (scroll * 0.2) % 48;
        for (var y = -48.0 + offset; y < h; y += 48) {
          for (var x = 24.0; x < w; x += 48) {
            canvas.drawCircle(Offset(x, y), 3, paint);
          }
        }
    }
  }
}

/// The placed parcels and the one falling onto them.
class _Tower extends Component with HasGameReference<PostPopPlayfield> {
  _Tower() : super(priority: 5);

  final Paint _guide = Paint()
    ..color = const Color(0x88FFF8EC)
    ..strokeWidth = 2;
  final Paint _ghost = Paint()
    ..color = const Color(0x99FFF8EC)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  @override
  void render(Canvas canvas) {
    final PostPopPlayfield g = game;
    if (!g.hasLayout) {
      return;
    }
    final StackLayout l = g.layout;
    final Round round = g.round;
    final double shift = round.towerShift;
    final double sx = g.shakeOffset;
    final List<Parcel> tower = round.tower;
    // Only the floors on screen.
    final int first = math.max(
      0,
      ((l.dockTop + g.scroll - l.height) / l.parcelHeight).floor() - 1,
    );
    for (var i = first; i < tower.length; i++) {
      final Parcel p = tower[i];
      final double bump = g.landingBump(i);
      final double top = l.topOf(i + 1) + g.scroll - bump * 4;
      final Rect rect = Rect.fromLTWH(
        l.xOf(p.x + shift - p.width / 2) + sx,
        top,
        p.width * l.unit,
        l.parcelHeight + bump * 4,
      );
      if (rect.top > l.height) {
        continue;
      }
      if (p.pallet) {
        ParcelArt.pallet(canvas, rect);
        continue;
      }
      ParcelArt.draw(
        canvas,
        rect,
        g.presentation.objectShape,
        p.color,
        p.kind,
        clock: g.clock,
      );
    }
    final Parcel? falling = round.falling;
    if (falling != null) {
      final double t = round.fallProgress;
      final double from = l.hangY;
      final double to = l.topOf(round.height) + g.scroll - l.parcelHeight;
      final double y = from + (to - from) * t * t;
      ParcelArt.draw(
        canvas,
        Rect.fromLTWH(
          l.xOf(falling.left),
          y,
          falling.width * l.unit,
          l.parcelHeight,
        ),
        g.presentation.objectShape,
        falling.color,
        falling.kind,
        clock: g.clock,
      );
    }
    if (g.guide && round.hanging != null) {
      final double x = l.xOf(round.topX) + sx;
      final double top = l.topOf(round.height) + g.scroll;
      for (var y = l.hangY + l.parcelHeight; y < top - 4; y += 14) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 7), _guide);
      }
      final double pulse = g.reduceMotion ? 0 : math.sin(g.clock * 6) * 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, top - l.parcelHeight / 2),
            width: round.topWidth * l.unit + pulse * 2,
            height: l.parcelHeight + pulse,
          ),
          const Radius.circular(6),
        ),
        _ghost,
      );
    }
  }
}

/// Rail, trolley, rope, the hanging parcel, and the wind sock.
class _Crane extends Component with HasGameReference<PostPopPlayfield> {
  _Crane() : super(priority: 8);

  final Paint _rope = Paint()
    ..color = const Color(0xFFB9C2E6)
    ..strokeWidth = 2.5;
  final Paint _sock = Paint();
  final Paint _streak = Paint()
    ..color = const Color(0x33FFFFFF)
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round;

  @override
  void render(Canvas canvas) {
    final PostPopPlayfield g = game;
    if (!g.hasLayout) {
      return;
    }
    final StackLayout l = g.layout;
    final Round round = g.round;
    final bool slim = g.presentation.containerLook == ContainerLook.slim;
    final double railH = slim ? 6 : 14;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(l.left - 10, l.railY - railH / 2, l.unit + 20, railH),
        Radius.circular(railH / 2),
      ),
      g.style.rail,
    );
    final Parcel? hanging = round.hanging;
    final double x = l.xOf(hanging == null ? round.hangingX : round.hangingX);
    // Trolley.
    final double trolleyW = slim ? 22 : 34;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, l.railY),
          width: trolleyW,
          height: railH + 10,
        ),
        const Radius.circular(6),
      ),
      g.style.stripe,
    );
    if (hanging != null) {
      final double top = l.hangY;
      canvas.drawLine(Offset(x, l.railY), Offset(x, top), _rope);
      canvas.drawCircle(Offset(x, top), 4, _rope);
      ParcelArt.draw(
        canvas,
        Rect.fromLTWH(
          x - hanging.width * l.unit / 2,
          top + 4,
          hanging.width * l.unit,
          l.parcelHeight,
        ),
        g.presentation.objectShape,
        hanging.color,
        hanging.kind,
        clock: g.clock,
      );
    } else {
      canvas.drawLine(Offset(x, l.railY), Offset(x, l.hangY * 0.8), _rope);
    }
    if (round.windActive) {
      _drawWind(canvas, l, round.wind, g.clock, g.reduceMotion);
    }
  }

  void _drawWind(
    Canvas canvas,
    StackLayout l,
    double wind,
    double clock,
    bool still,
  ) {
    final double strength = (wind.abs() / 0.3).clamp(0.0, 1.0);
    final double dir = wind >= 0 ? 1 : -1;
    final Offset pole = Offset(l.width - 34, l.railY + 26);
    _sock.color = const Color(0xFFB9C2E6);
    canvas.drawLine(pole, pole + const Offset(0, 46), _rope);
    // The sock points the way the wind blows; longer when stronger.
    final double len = 14 + 34 * strength;
    final double flap = still ? 0 : math.sin(clock * 12) * 3 * strength;
    final Path sock = Path()
      ..moveTo(pole.dx, pole.dy)
      ..lineTo(pole.dx + dir * len, pole.dy + 4 + flap)
      ..lineTo(pole.dx + dir * len, pole.dy + 10 + flap)
      ..lineTo(pole.dx, pole.dy + 16)
      ..close();
    _sock.color = strength < 0.05
        ? const Color(0x88B9C2E6)
        : PlayfieldPalette.coral;
    canvas.drawPath(sock, _sock);
    if (strength < 0.05 || still) {
      return;
    }
    // Streaks drifting across the sky.
    for (var i = 0; i < 6; i++) {
      final double speed = 120 + 220 * strength;
      final double span = l.width + 80;
      final double raw = (clock * speed + i * span / 6) % span - 40;
      final double sx = dir > 0 ? raw : l.width - raw;
      final double sy = l.hangY + 40 + i * l.height * 0.07;
      canvas.drawLine(Offset(sx, sy), Offset(sx - dir * 26, sy), _streak);
    }
  }
}

mixin _Transient on Component {}

/// A cut-off piece or a missed parcel tumbling down.
class _Debris extends Component
    with _Transient, HasGameReference<PostPopPlayfield> {
  _Debris({
    required this.piece,
    required this.shape,
    required Offset start,
    required this.size,
    required this.shards,
  }) : _x = start.dx,
       _y = start.dy,
       _vx = (piece.x < 0.5 ? -1 : 1) * 60,
       super(priority: 6);

  final FallingPiece piece;
  final ObjectShape shape;
  final Size size;
  final bool shards;
  double _x;
  double _y;
  final double _vx;
  double _vy = 0;
  double _angle = 0;
  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    _vy += 1500 * dt;
    _x += _vx * dt;
    _y += _vy * dt;
    _angle += dt * (_vx > 0 ? 3 : -3);
    if (_age > 2 || _y > game.size.y + 200) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    canvas.translate(_x, _y);
    canvas.rotate(_angle);
    if (shards) {
      final Paint p = PlayfieldPaints.fill(piece.color);
      for (var i = 0; i < 6; i++) {
        final double a = i * math.pi / 3 + _age * 4;
        final Offset o = Offset(math.cos(a), math.sin(a)) * (_age * 160);
        canvas.drawRect(
          Rect.fromCenter(
            center: o,
            width: size.height * 0.5,
            height: size.height * 0.4,
          ),
          p,
        );
      }
    } else {
      ParcelArt.draw(
        canvas,
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width,
          height: size.height,
        ),
        shape,
        piece.color,
        piece.kind,
      );
    }
    canvas.restore();
  }
}

/// A gold outline that grows off a perfect landing.
class _Ring extends Component with _Transient {
  _Ring({required this.center, required this.width}) : super(priority: 7);

  final Offset center;
  final double width;
  final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  double _age = 0;
  static const double _life = 0.45;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= _life) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final double t = (_age / _life).clamp(0.0, 1.0);
    _paint.color = PlayfieldPalette.gold.withValues(alpha: 1 - t);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: width + 40 * t,
          height: 24 + 30 * t,
        ),
        const Radius.circular(10),
      ),
      _paint,
    );
  }
}

class _Burst extends Component with _Transient {
  _Burst({required Offset origin, required Color color, required int count})
    : _paint = Paint()..color = color,
      _xs = List<double>.filled(count, origin.dx),
      _ys = List<double>.filled(count, origin.dy),
      _vx = List<double>.filled(count, 0),
      _vy = List<double>.filled(count, 0),
      _r = List<double>.filled(count, 0),
      _color = color,
      super(priority: 18) {
    final math.Random random = math.Random();
    for (var i = 0; i < count; i++) {
      final double a = -math.pi * random.nextDouble();
      final double speed = 140 + random.nextDouble() * 160;
      _vx[i] = math.cos(a) * speed;
      _vy[i] = math.sin(a) * speed;
      _r[i] = 3 + random.nextDouble() * 4;
    }
  }

  final Paint _paint;
  final Color _color;
  final List<double> _xs;
  final List<double> _ys;
  final List<double> _vx;
  final List<double> _vy;
  final List<double> _r;
  double _age = 0;
  static const double _life = 0.5;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    for (var i = 0; i < _xs.length; i++) {
      _vy[i] += 600 * dt;
      _xs[i] += _vx[i] * dt;
      _ys[i] += _vy[i] * dt;
    }
    if (_age >= _life) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final double fade = (1 - _age / _life).clamp(0.0, 1.0);
    _paint.color = _color.withValues(alpha: fade);
    for (var i = 0; i < _xs.length; i++) {
      canvas.drawCircle(
        Offset(_xs[i], _ys[i]),
        _r[i] * (0.5 + fade * 0.5),
        _paint,
      );
    }
  }
}

class _FloatingText extends Component with _Transient {
  _FloatingText({
    required String text,
    required this.x,
    required this.y,
    required Color color,
    required double size,
    required this.life,
  }) : painter = TextPainter(
         text: TextSpan(
           text: text,
           style: TextStyle(
             fontFamily: PostPopPlayfield.fontFamily,
             color: color,
             fontSize: size,
             fontWeight: FontWeight.w900,
             shadows: const <Shadow>[
               Shadow(
                 color: Color(0x88000000),
                 offset: Offset(0, 3),
                 blurRadius: 4,
               ),
             ],
           ),
         ),
         textDirection: TextDirection.ltr,
       )..layout(),
       super(priority: 20);

  final TextPainter painter;
  final double life;
  double x;
  double y;
  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    y -= 40 * dt;
    if (_age >= life) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final double t = (_age / 0.18).clamp(0.0, 1.0);
    final double pop = _easeOutBack(t);
    final double fade = _age > life * 0.6
        ? (1 - (_age - life * 0.6) / (life * 0.4)).clamp(0.0, 1.0)
        : 1;
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(pop.clamp(0.01, 2));
    if (fade < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
    }
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height));
    if (fade < 1) {
      canvas.restore();
    }
    canvas.restore();
  }
}

double _easeOutBack(double t) {
  const double c1 = 1.70158;
  const double c3 = c1 + 1;
  return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2);
}
