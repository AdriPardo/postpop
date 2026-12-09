import 'dart:math';

import 'package:postpop/rules/adaptive_pace.dart';
import 'package:postpop/rules/difficulty.dart';
import 'package:postpop/rules/object_color.dart';
import 'package:postpop/rules/parcel.dart';
import 'package:postpop/rules/round_config.dart';
import 'package:postpop/rules/round_event.dart';
import 'package:postpop/rules/round_result.dart';
import 'package:postpop/rules/round_transitions.dart';

export 'package:postpop/rules/parcel.dart';
export 'package:postpop/rules/round_transitions.dart' show RoundStatus;

/// One endless stacking round.
///
/// A parcel swings from the crane. [drop] lets it go; it falls straight down
/// (pushed by the wind, once there is wind) onto the top of the tower:
///
/// - Within [RoundConfig.perfectTolerance] of the center: PERFECT. It snaps
///   into place, the perfect streak grows, and every few perfects in a row
///   the parcel grows back a little.
/// - Overlapping: it lands, and the part hanging over the edge is cut off.
///   The next parcel is as wide as what is left.
/// - Not overlapping, or trimmed thinner than [RoundConfig.minWidth]: it
///   falls and costs a life, and the crane sets a wide pallet on top to
///   build on again. A fragile parcel that lands too far off breaks
///   and costs a life too.
///
/// At zero lives the round stops. Swing speed grows without a ceiling;
/// special parcels, wind, and sway arrive one at a time on the difficulty
/// clock. Paused time moves nothing.
class Round {
  Round({
    this.config = const RoundConfig(),
    Random? random,
    List<ObjectColor>? scriptedColors,
    Set<String>? knownNovelties,
  }) : _random = random ?? Random(),
       knownNovelties = knownNovelties ?? <String>{},
       _scriptedColors = scriptedColors == null
           ? null
           : List<ObjectColor>.of(scriptedColors),
       _difficulty = DifficultyCursor(steps: config.difficultySteps),
       _pace = AdaptivePace(config.pace),
       score = 0,
       lives = config.startingLives,
       _status = RoundStatus.playing;

  final RoundConfig config;
  final Random _random;

  /// Novelties the player has already been shown a banner for, by
  /// [noveltyKey]. Only the first time ever stops the crane for a banner.
  final Set<String> knownNovelties;
  final List<ObjectColor>? _scriptedColors;
  final DifficultyCursor _difficulty;
  AdaptivePace _pace;

  /// Placed parcels, from the bottom up. The dock is not in the list.
  final List<Parcel> _tower = <Parcel>[];
  Parcel? _hanging;
  Parcel? _falling;
  double _fallLeft = 0;
  double _fallTotal = 1;
  double _swingPhase = 0;
  double _wind = 0;
  double _windStartedAt = 0;
  double _swayClock = 0;

  int score;
  int lives;
  RoundStatus _status;
  int _nextId = 1;
  int _scriptIndex = 0;
  bool _started = false;

  int combo = 0;
  int bestCombo = 0;
  int cleanStreak = 0;
  int bestCleanStreak = 0;
  int perfectStreak = 0;
  int mistakes = 0;
  int objectsSorted = 0;
  int perfectSorts = 0;
  int bombsDodged = 0;
  int coinsCollected = 0;
  int feversReached = 0;
  double elapsed = 0;
  int eventSerial = 0;
  int milestonesReached = 0;
  RoundEvent lastEvent = RoundEvent.none;
  bool lastEventMilestone = false;
  bool lastEventPerfect = false;
  bool lastEventGrew = false;
  ObjectKind lastEventKind = ObjectKind.normal;
  int lastPoints = 0;

  /// What fell off with the latest drop, if anything, for the playfield.
  FallingPiece? lastPiece;
  bool secondChanceUsed = false;
  bool continueUsed = false;

  /// Increments each time the schedule adds something new.
  int unlockSerial = 0;
  RoundUnlock lastUnlock = RoundUnlock.none;
  ObjectKind? lastUnlockedKind;

  /// [noveltyKey] of the latest unlock, or null.
  String? lastUnlockKey;

  /// True when the latest unlock was new to the player and deserves a
  /// banner; false when it arrived quietly.
  bool lastUnlockAnnounced = false;

  final List<int> _sortedByColor = List<int>.filled(
    ObjectColor.values.length,
    0,
  );
  final List<ScoreMark> _scoreMarks = <ScoreMark>[];

  double _slowUntil = -1;
  double _feverUntil = -1;
  double _calmUntil = -1;
  double _freezeLeft = 0;
  ObjectKind? _forcedKind;

  /// Lives lost so far, by cause: parcels that fell, and fragile parcels
  /// that broke. Wrong taps do not exist in this game and stay at 0.
  int livesLostToMisses = 0;
  int livesLostToWrongTaps = 0;
  int livesLostToBombs = 0;

  RoundStatus get status => _status;
  bool get isGameOver => _status == RoundStatus.gameOver;
  bool get isPaused => _status == RoundStatus.paused;
  bool get slowMotionActive => elapsed < _slowUntil;
  bool get feverActive => elapsed < _feverUntil;
  double get feverLeft => feverActive ? _feverUntil - elapsed : 0;

  /// True while the crane stands still for a new novelty.
  bool get frozen => _freezeLeft > 0;
  double get freezeLeft => _freezeLeft;

  /// The tower, bottom first. Live list: do not change it.
  List<Parcel> get tower => _tower;

  /// Floors built this round.
  int get height => _tower.length;

  /// The parcel on the crane, or null while one is falling.
  Parcel? get hanging => _hanging;

  /// The parcel on its way down, or null.
  Parcel? get falling => _falling;

  /// How far down the falling parcel is, from 0 (crane) to 1 (landed).
  double get fallProgress =>
      _falling == null ? 0 : 1 - (_fallLeft / _fallTotal).clamp(0, 1);

  /// Width of the dock the tower stands on.
  double get dockWidth => config.startWidth;

  /// Sideways push on the next fall, in widths per second. Negative is left.
  double get wind => _difficulty.wind ? _wind : 0;

  bool get windActive => _difficulty.wind;
  bool get swayActive => _difficulty.sway;

  /// How far the whole tower stands from where it was built, right now.
  double get towerShift => _difficulty.sway
      ? config.swayAmplitude * sin(_swayClock * config.swaySpeed)
      : 0;

  /// Center of the top of the tower now (the dock when empty), in widths.
  double get topX => (_tower.isEmpty ? 0.5 : _tower.last.x) + towerShift;

  /// Width of the top of the tower (the dock when empty).
  double get topWidth => _tower.isEmpty ? dockWidth : _tower.last.width;

  /// Swing speed multiplier from the endless growth alone. 1 at the start.
  double get speedMultiplier => 1 + config.speedGrowth * _pace.clock;

  /// Swing speed now as a multiple of a new player's opening speed.
  double get topSpeed => _pace.config.startSpeed * speedMultiplier;

  /// Radians per second the crane swings right now, slow motion included.
  double get swingRate {
    var rate =
        config.swingSpeed *
        speedMultiplier *
        _pace.config.startSpeed *
        _pace.speedFactor;
    if (_hanging?.kind == ObjectKind.heavy) {
      rate *= config.heavySwing;
    }
    if (slowMotionActive) {
      rate *= config.slowMotionFactor;
    }
    return rate;
  }

  /// Where the hanging parcel is now, in widths.
  double get hangingX => 0.5 + config.swingAmplitude * sin(_swingPhase);

  /// Swing angle phase, for drawing the rope.
  double get swingPhase => _swingPhase;

  /// Kept for the HUD and missions: every parcel has a color.
  int get activeColors => ObjectColor.values.length;

  /// One crane. The shell reads this as "lanes".
  int get lanes => 1;

  Set<ObjectKind> get unlockedKinds => _difficulty.unlocked;
  double get difficultyClock => _pace.clock;
  double get pace => _pace.pace;
  int get difficultyStep => _difficulty.applied;
  int get multiplier => config.combos.multiplierFor(combo);

  /// Parcels of [color] placed this round.
  int sortedOf(ObjectColor color) => _sortedByColor[color.index];

  /// Hangs the first parcel.
  void begin() {
    if (_started || isGameOver) {
      return;
    }
    _started = true;
    _swingPhase = _random.nextBool() ? pi / 2 : -pi / 2;
    _hangNext();
  }

  /// Starts a fresh round. [pace] replaces the pace settings, so a new round
  /// can follow the player's latest results.
  void restart({PaceConfig? pace}) {
    if (pace != null) {
      _pace = AdaptivePace(pace);
    }
    score = 0;
    lives = config.startingLives;
    _status = RoundStatus.playing;
    _tower.clear();
    _hanging = null;
    _falling = null;
    _fallLeft = 0;
    _wind = 0;
    _windStartedAt = 0;
    _swayClock = 0;
    _freezeLeft = 0;
    _calmUntil = -1;
    livesLostToMisses = 0;
    livesLostToWrongTaps = 0;
    livesLostToBombs = 0;
    _scoreMarks.clear();
    _pace.reset();
    _difficulty.reset();
    _scriptIndex = 0;
    _started = false;
    combo = 0;
    bestCombo = 0;
    cleanStreak = 0;
    bestCleanStreak = 0;
    perfectStreak = 0;
    mistakes = 0;
    objectsSorted = 0;
    perfectSorts = 0;
    bombsDodged = 0;
    coinsCollected = 0;
    feversReached = 0;
    elapsed = 0;
    eventSerial = 0;
    milestonesReached = 0;
    lastEvent = RoundEvent.none;
    lastEventMilestone = false;
    lastEventPerfect = false;
    lastEventGrew = false;
    lastEventKind = ObjectKind.normal;
    lastPoints = 0;
    lastPiece = null;
    secondChanceUsed = false;
    continueUsed = false;
    unlockSerial = 0;
    lastUnlock = RoundUnlock.none;
    lastUnlockedKind = null;
    lastUnlockKey = null;
    lastUnlockAnnounced = false;
    _sortedByColor.fillRange(0, _sortedByColor.length, 0);
    _slowUntil = -1;
    _feverUntil = -1;
    _forcedKind = null;
    begin();
  }

  bool pause() {
    if (!RoundTransitions.canPause(_status)) {
      return false;
    }
    _status = RoundStatus.paused;
    return true;
  }

  bool resume() {
    if (!RoundTransitions.canResume(_status)) {
      return false;
    }
    _status = RoundStatus.playing;
    return true;
  }

  /// Restores one life, once, while the round is still playing.
  bool restoreOneLife() {
    if (_status != RoundStatus.playing || secondChanceUsed) {
      return false;
    }
    if (lives <= 0 || lives >= config.startingLives) {
      return false;
    }
    secondChanceUsed = true;
    lives += 1;
    return true;
  }

  /// Slows the crane for [seconds] of playing time. One charge at a time.
  bool startSlowMotion({double? seconds}) {
    if (_status != RoundStatus.playing || slowMotionActive) {
      return false;
    }
    final double duration = seconds ?? config.slowMotionSeconds;
    if (duration <= 0) {
      return false;
    }
    _slowUntil = elapsed + duration;
    return true;
  }

  /// Returns from game over with one life, once. The tower stays; the next
  /// parcel is as wide as the top, but never thinner than a fair minimum.
  bool continueOnce() {
    if (!RoundTransitions.canContinue(_status) || continueUsed) {
      return false;
    }
    continueUsed = true;
    lives = 1;
    _status = RoundStatus.playing;
    _setPallet();
    if (_falling == null) {
      _hangNext();
    }
    return true;
  }

  /// Lets go of the hanging parcel. False when there is nothing to drop, the
  /// round is not playing, or the crane is frozen for a banner.
  bool drop() {
    final Parcel? parcel = _hanging;
    if (_status != RoundStatus.playing || frozen || parcel == null) {
      return false;
    }
    parcel.x = hangingX;
    _hanging = null;
    _falling = parcel;
    _fallTotal =
        config.dropSeconds *
        (parcel.kind == ObjectKind.heavy ? config.heavyDrop : 1);
    _fallLeft = _fallTotal;
    return true;
  }

  /// Lets go of the hanging parcel [offset] widths from the center of the
  /// top of the tower and lands it at once, as [kind] and [color] when
  /// given. For tests and scripted demos; play uses [drop].
  bool landAt(double offset, {ObjectKind? kind, ObjectColor? color}) {
    final Parcel? hanging = _hanging;
    if (_status != RoundStatus.playing || hanging == null) {
      return false;
    }
    final Parcel parcel = Parcel(
      id: hanging.id,
      color: color ?? hanging.color,
      kind: kind ?? hanging.kind,
      width: hanging.width,
      x: topX + offset,
    );
    _hanging = null;
    _land(parcel);
    return true;
  }

  /// Swings the crane, moves the falling parcel, and lands it.
  void tick(double dt) {
    if (_status != RoundStatus.playing || dt <= 0) {
      return;
    }
    if (_freezeLeft > 0) {
      _freezeLeft = max(0, _freezeLeft - dt);
      return;
    }
    elapsed += dt;
    final bool calm = elapsed >= _calmUntil;
    _difficulty.catchUp(
      _pace.advance(dt, lives: lives, startingLives: config.startingLives),
      maxNovelties: calm ? 1 : 0,
    );
    if (_difficulty.fresh.isNotEmpty) {
      _calmUntil = elapsed + config.noveltyGap;
      _noteUnlocks();
      if (frozen) {
        return;
      }
    }
    if (_difficulty.sway) {
      _swayClock += dt * (slowMotionActive ? config.slowMotionFactor : 1);
    }
    if (_hanging != null) {
      _swingPhase += swingRate * dt;
      if (_swingPhase > 2 * pi) {
        _swingPhase -= 2 * pi;
      }
    }
    final Parcel? falling = _falling;
    if (falling != null) {
      final double step = min(dt, _fallLeft);
      falling.x += wind * step;
      _fallLeft -= dt;
      if (_fallLeft <= 0) {
        _land(falling);
      }
    }
  }

  RoundResult toResult({String mode = 'endless'}) {
    return RoundResult(
      score: score,
      bestCombo: bestCombo,
      bestCleanStreak: bestCleanStreak,
      mistakes: mistakes,
      objectsSorted: objectsSorted,
      durationSeconds: elapsed,
      difficultyStep: difficultyStep,
      difficultyClock: _pace.clock,
      averagePace: _pace.averagePace,
      topSpeed: topSpeed,
      livesLostToMisses: livesLostToMisses,
      livesLostToWrongTaps: livesLostToWrongTaps,
      livesLostToBombs: livesLostToBombs,
      scoreMarks: List<ScoreMark>.of(_scoreMarks),
      gameOver: isGameOver,
      perfectSorts: perfectSorts,
      bombsDodged: bombsDodged,
      coinsCollected: coinsCollected,
      feversReached: feversReached,
      sortedByColor: List<int>.unmodifiable(_sortedByColor),
      mode: mode,
    );
  }

  void _land(Parcel parcel) {
    _falling = null;
    lastPiece = null;
    lastEventGrew = false;
    lastEventKind = parcel.kind;
    final double top = topX;
    final double width = topWidth;
    final double offset = parcel.x - top;
    final double overlap =
        min(parcel.right, top + width / 2) - max(parcel.left, top - width / 2);
    final int floor = _tower.length;
    if (overlap <= 0 || overlap < config.minWidth) {
      lastPiece = FallingPiece(
        x: parcel.x,
        width: parcel.width,
        floor: floor,
        color: parcel.color,
        kind: parcel.kind,
      );
      _registerMistake(event: RoundEvent.miss);
      return;
    }
    final bool perfect = offset.abs() <= config.perfectTolerance;
    if (parcel.kind == ObjectKind.fragile &&
        !perfect &&
        offset.abs() > parcel.width * config.fragileTolerance) {
      lastPiece = FallingPiece(
        x: parcel.x,
        width: parcel.width,
        floor: floor,
        color: parcel.color,
        kind: parcel.kind,
      );
      _registerMistake(event: RoundEvent.broken);
      return;
    }
    if (perfect) {
      parcel.x = top;
      perfectStreak += 1;
      perfectSorts += 1;
      if (config.growEvery > 0 &&
          perfectStreak % config.growEvery == 0 &&
          parcel.width < config.startWidth) {
        parcel.width = min(config.startWidth, parcel.width + config.growAmount);
        lastEventGrew = true;
      }
    } else {
      perfectStreak = 0;
      final double left = max(parcel.left, top - width / 2);
      final double right = min(parcel.right, top + width / 2);
      final double cutLeft = left - parcel.left;
      final double cutRight = parcel.right - right;
      if (cutLeft > 0.001 || cutRight > 0.001) {
        lastPiece = cutLeft > cutRight
            ? FallingPiece(
                x: parcel.left + cutLeft / 2,
                width: cutLeft,
                floor: floor,
                color: parcel.color,
                kind: parcel.kind,
              )
            : FallingPiece(
                x: right + cutRight / 2,
                width: cutRight,
                floor: floor,
                color: parcel.color,
                kind: parcel.kind,
              );
      }
      _pace.notePlacement((right - left) / parcel.width);
      parcel.width = right - left;
      parcel.x = (left + right) / 2;
    }
    // Store in tower coordinates, so the sway moves it with the rest.
    parcel.x -= towerShift;
    _tower.add(parcel);
    _scorePlaced(parcel, perfect: perfect);
    _hangNext();
  }

  void _scorePlaced(Parcel parcel, {required bool perfect}) {
    combo += 1;
    bestCombo = max(bestCombo, combo);
    cleanStreak += 1;
    bestCleanStreak = max(bestCleanStreak, cleanStreak);
    objectsSorted += 1;
    _sortedByColor[parcel.color.index] += 1;
    if (perfect &&
        config.feverEvery > 0 &&
        perfectStreak % config.feverEvery == 0) {
      _feverUntil = elapsed + config.feverSeconds;
      feversReached += 1;
    }
    if (perfect) {
      _pace.noteCorrect(perfect: true);
    }
    if (parcel.kind == ObjectKind.coin) {
      coinsCollected += 1;
    }
    var base = config.pointsPerCorrect + (perfect ? config.perfectBonus : 0);
    if (parcel.kind == ObjectKind.golden) {
      base *= config.wildMultiplier;
    }
    var points = base * config.combos.multiplierFor(combo);
    if (feverActive) {
      points *= config.feverMultiplier;
    }
    if (parcel.kind == ObjectKind.fragile) {
      bombsDodged += 1;
      _pace.noteDodge();
      points += config.dodgePoints;
    }
    final bool milestone = config.combos.isMilestone(combo);
    if (milestone) {
      milestonesReached += 1;
    }
    score += points;
    lastPoints = points;
    _scoreMarks.add(ScoreMark(score: score, elapsedSeconds: elapsed));
    lastEvent = RoundEvent.placed;
    lastEventMilestone = milestone;
    lastEventPerfect = perfect;
    eventSerial += 1;
  }

  void _registerMistake({required RoundEvent event}) {
    combo = 0;
    cleanStreak = 0;
    perfectStreak = 0;
    lastPoints = 0;
    lastEventMilestone = false;
    lastEventPerfect = false;
    _feverUntil = -1;
    mistakes += 1;
    _pace.noteMistake();
    if (event == RoundEvent.broken) {
      livesLostToBombs += 1;
    } else {
      livesLostToMisses += 1;
    }
    lives -= 1;
    if (lives <= 0) {
      lives = 0;
      _status = RoundStatus.gameOver;
      lastEvent = RoundEvent.gameOver;
    } else {
      lastEvent = event;
      _setPallet();
      _hangNext();
    }
    eventSerial += 1;
  }

  /// After a lost life the crane sets a wide pallet on top, centered where
  /// the top was, so a thin tower does not spiral into the next miss.
  void _setPallet() {
    final double width = max(topWidth, config.startWidth * config.palletShare);
    _tower.add(
      Parcel(
        id: _nextId,
        color: ObjectColor.yellow,
        width: width,
        x: (_tower.isEmpty ? 0.5 : _tower.last.x).clamp(
          width / 2,
          1 - width / 2,
        ),
        pallet: true,
      ),
    );
    _nextId += 1;
  }

  void _hangNext() {
    final double width = max(topWidth, config.minWidth * 2);
    final ObjectKind kind = _nextKind();
    _hanging = Parcel(
      id: _nextId,
      color: _nextColor(),
      kind: kind,
      width: width,
    );
    _nextId += 1;
    if (_difficulty.wind) {
      final double strength =
          config.windMax *
          (1 + config.windGrowth * (_pace.clock - _windStartedAt));
      // Calm now and then, so the flag is worth a look.
      _wind = _random.nextDouble() < 0.2
          ? 0
          : (_random.nextDouble() * 2 - 1) * strength;
    }
  }

  void _noteUnlocks() {
    for (final DifficultyStep step in _difficulty.fresh) {
      final String key = noveltyKey(step);
      lastUnlockKey = key;
      lastUnlockAnnounced = knownNovelties.add(key);
      if (lastUnlockAnnounced) {
        _freezeLeft = config.unlockFreezeSeconds;
      }
      final ObjectKind? kind = step.unlock;
      if (kind != null) {
        lastUnlock = RoundUnlock.kind;
        lastUnlockedKind = kind;
        _forcedKind = kind;
      } else if (step.wind) {
        lastUnlock = RoundUnlock.wind;
        lastUnlockedKind = null;
        _windStartedAt = _pace.clock;
      } else {
        lastUnlock = RoundUnlock.sway;
        lastUnlockedKind = null;
      }
      unlockSerial += 1;
    }
  }

  /// Stable name of what [step] adds, such as `kind_coin` or `wind`.
  String noveltyKey(DifficultyStep step) {
    final ObjectKind? kind = step.unlock;
    if (kind != null) {
      return 'kind_${kind.name}';
    }
    return step.wind ? 'wind' : 'sway';
  }

  ObjectKind _nextKind() {
    final ObjectKind? forced = _forcedKind;
    if (forced != null) {
      _forcedKind = null;
      return forced;
    }
    if (_difficulty.unlocked.isEmpty) {
      return ObjectKind.normal;
    }
    final double roll = _random.nextDouble();
    var edge = 0.0;
    for (final ObjectKind kind in ObjectKind.values) {
      if (!_difficulty.unlocked.contains(kind)) {
        continue;
      }
      edge += config.specialChances[kind] ?? 0;
      if (roll < edge) {
        return kind;
      }
    }
    return ObjectKind.normal;
  }

  ObjectColor _nextColor() {
    final List<ObjectColor>? scripted = _scriptedColors;
    if (scripted != null && _scriptIndex < scripted.length) {
      final ObjectColor color = scripted[_scriptIndex];
      _scriptIndex += 1;
      return color;
    }
    return ObjectColor.values[_random.nextInt(ObjectColor.values.length)];
  }
}
