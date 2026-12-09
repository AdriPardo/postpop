import 'package:postpop/rules/object_color.dart';

/// One moment in a round when the schedule adds one thing.
///
/// [atSeconds] is on the difficulty clock (see `AdaptivePace`); paused time
/// does not count. Swing speed is not here: it grows on its own, without a
/// ceiling (see `RoundConfig.speedGrowth`).
class DifficultyStep {
  const DifficultyStep({
    required this.atSeconds,
    this.unlock,
    this.wind = false,
    this.sway = false,
  }) : assert(atSeconds >= 0, 'atSeconds must be >= 0'),
       assert(unlock != null || wind || sway, 'a step must change a value');

  final double atSeconds;

  /// A special parcel that may appear from this step on.
  final ObjectKind? unlock;

  /// From this step on, wind pushes falling parcels sideways.
  final bool wind;

  /// From this step on, the tower sways slowly from side to side.
  final bool sway;

  /// Every step adds something to learn. The round brings them one at a time.
  bool get isNovelty => true;
}

/// Plays the schedule forward. The round owns one of these.
class DifficultyCursor {
  DifficultyCursor({required this.steps});

  final List<DifficultyStep> steps;
  bool wind = false;
  bool sway = false;
  final Set<ObjectKind> unlocked = <ObjectKind>{};
  int applied = 0;

  /// Steps applied by the latest [catchUp], in order. Cleared on each call.
  final List<DifficultyStep> fresh = <DifficultyStep>[];

  /// Applies every step whose time is at or before [clock], but at most
  /// [maxNovelties] of them. The rest wait, in order, for a later call.
  void catchUp(double clock, {int maxNovelties = 1 << 30}) {
    fresh.clear();
    var novelties = 0;
    while (applied < steps.length && clock >= steps[applied].atSeconds) {
      if (novelties >= maxNovelties) {
        break;
      }
      novelties += 1;
      final DifficultyStep step = steps[applied];
      final ObjectKind? kind = step.unlock;
      if (kind != null) {
        unlocked.add(kind);
      }
      wind = wind || step.wind;
      sway = sway || step.sway;
      fresh.add(step);
      applied += 1;
    }
  }

  void reset() {
    wind = false;
    sway = false;
    unlocked.clear();
    fresh.clear();
    applied = 0;
  }
}

/// The endless ramp. Something new every 15 to 30 seconds, never two at once:
///
/// - 14 s parcels with a coin. 30 s golden urgent mail (double points).
/// - 50 s wind pushes falling parcels. 72 s fragile parcels.
/// - 95 s heavy parcels that swing and drop faster.
/// - 125 s the tower starts swaying.
///
/// Each waits until the previous one has had `RoundConfig.noveltyGap` seconds
/// of play, and the swing keeps speeding up the whole time.
const List<DifficultyStep> defaultDifficultySteps = <DifficultyStep>[
  DifficultyStep(atSeconds: 14, unlock: ObjectKind.coin),
  DifficultyStep(atSeconds: 30, unlock: ObjectKind.golden),
  DifficultyStep(atSeconds: 50, wind: true),
  DifficultyStep(atSeconds: 72, unlock: ObjectKind.fragile),
  DifficultyStep(atSeconds: 95, unlock: ObjectKind.heavy),
  DifficultyStep(atSeconds: 125, sway: true),
];
