import 'package:postpop/rules/adaptive_pace.dart';
import 'package:postpop/rules/combo.dart';
import 'package:postpop/rules/difficulty.dart';
import 'package:postpop/rules/object_color.dart';

/// Balance values for one stacking round.
///
/// Horizontal sizes are fractions of the playfield width: 0 is the left edge,
/// 1 the right edge. The rules never see pixels.
class RoundConfig {
  const RoundConfig({
    this.pointsPerCorrect = 10,
    this.startingLives = 3,
    this.swingSpeed = 2.1,
    this.swingAmplitude = 0.3,
    this.startWidth = 0.4,
    this.minWidth = 0.035,
    this.perfectTolerance = 0.018,
    this.growEvery = 3,
    this.growAmount = 0.025,
    this.palletShare = 0.75,
    this.dropSeconds = 0.34,
    this.combos = defaultComboTable,
    this.difficultySteps = defaultDifficultySteps,
    this.slowMotionFactor = 0.55,
    this.slowMotionSeconds = 6,
    this.perfectBonus = 10,
    this.wildMultiplier = 2,
    this.dodgePoints = 15,
    this.feverEvery = 5,
    this.feverSeconds = 6,
    this.feverMultiplier = 2,
    this.fragileTolerance = 0.22,
    this.heavySwing = 1.3,
    this.heavyDrop = 0.55,
    this.windMax = 0.22,
    this.windGrowth = 0.002,
    this.swayAmplitude = 0.08,
    this.swaySpeed = 0.9,
    this.specialChances = defaultSpecialChances,
    this.pace = PaceConfig.fixed,
    this.speedGrowth = 0.006,
    this.unlockFreezeSeconds = 1.6,
    this.noveltyGap = 8,
  }) : assert(startingLives > 0, 'startingLives must be positive'),
       assert(swingSpeed > 0, 'swingSpeed must be positive'),
       assert(startWidth > minWidth, 'startWidth must be above minWidth');

  final int pointsPerCorrect;
  final int startingLives;

  /// Swing speed of the crane at the opening, in radians per second.
  final double swingSpeed;

  /// How far the hanging parcel travels from the center to each side.
  final double swingAmplitude;

  /// Width of the loading dock and of the first parcel.
  final double startWidth;

  /// A parcel trimmed thinner than this slips off and costs a life.
  final double minWidth;

  /// Landing this close to the center of the top parcel is a PERFECT: it
  /// snaps into place and nothing is trimmed.
  final double perfectTolerance;

  /// Every [growEvery] perfects in a row the parcel grows by [growAmount],
  /// up to [startWidth].
  final int growEvery;
  final double growAmount;

  /// After a lost life the pallet is at least this share of [startWidth].
  final double palletShare;

  /// Seconds a parcel takes to fall onto the tower.
  final double dropSeconds;

  final ComboTable combos;
  final List<DifficultyStep> difficultySteps;

  /// How fast the difficulty clock plays, and the faster start for players
  /// who already handle more.
  final PaceConfig pace;

  /// Swing speed grows by this share per second of difficulty clock, forever.
  final double speedGrowth;

  /// Seconds everything stands still while a brand-new novelty is announced.
  final double unlockFreezeSeconds;

  /// Seconds of play between two novelties.
  final double noveltyGap;

  final double slowMotionFactor;
  final double slowMotionSeconds;

  /// Extra base points for a perfect landing, also multiplied by the combo.
  final int perfectBonus;

  /// Points multiplier for golden urgent mail.
  final int wildMultiplier;

  /// Bonus points for landing a fragile parcel safely.
  final int dodgePoints;

  /// Fever starts each time the perfect streak reaches a multiple of this.
  final int feverEvery;
  final double feverSeconds;
  final int feverMultiplier;

  /// A fragile parcel breaks when it lands further than this share of its
  /// width from the center of the parcel below.
  final double fragileTolerance;

  /// A heavy parcel swings this much faster and falls in this share of the
  /// usual time.
  final double heavySwing;
  final double heavyDrop;

  /// Strongest wind at first, in widths per second while falling, and how
  /// much stronger it gets per second of difficulty clock after it starts.
  final double windMax;
  final double windGrowth;

  /// How far the tower sways to each side, and how fast, once it does.
  final double swayAmplitude;
  final double swaySpeed;

  /// Spawn chance of each unlocked special kind. The rest are normal.
  final Map<ObjectKind, double> specialChances;
}

const Map<ObjectKind, double> defaultSpecialChances = <ObjectKind, double>{
  ObjectKind.golden: 0.07,
  ObjectKind.fragile: 0.1,
  ObjectKind.coin: 0.09,
  ObjectKind.heavy: 0.1,
};
