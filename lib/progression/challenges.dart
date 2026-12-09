import 'package:postpop/rules/round_result.dart';

/// What a challenge compares against a [RoundResult].
///
/// One evaluator handles every entry. New goals are new rows, not new classes.
enum ChallengeKind {
  score,
  combo,
  cleanSorts,
  objectsSorted,
  scoreWithin,
  scoreWithMistakes,
  gamesPlayed,
  perfectSorts,
  bombsDodged,
  fevers,
  surviveSeconds,
}

class ChallengeDefinition {
  const ChallengeDefinition({
    required this.id,
    required this.title,
    required this.kind,
    required this.target,
    required this.rewardCoins,
    this.withinSeconds,
    this.maxMistakes,
  });

  final String id;
  final String title;
  final ChallengeKind kind;
  final int target;
  final int rewardCoins;
  final double? withinSeconds;
  final int? maxMistakes;
}

/// One-round goals, sized for skilled play: the top ones take real mastery.
/// Ids carry the target, so an old, easier goal never counts for a new one.
const List<ChallengeDefinition> challengeCatalog = <ChallengeDefinition>[
  ChallengeDefinition(
    id: 'score.1000',
    title: 'Reach 1000 points',
    kind: ChallengeKind.score,
    target: 1000,
    rewardCoins: 20,
  ),
  ChallengeDefinition(
    id: 'score.2500',
    title: 'Reach 2500 points',
    kind: ChallengeKind.score,
    target: 2500,
    rewardCoins: 40,
  ),
  ChallengeDefinition(
    id: 'score.5000',
    title: 'Reach 5000 points',
    kind: ChallengeKind.score,
    target: 5000,
    rewardCoins: 70,
  ),
  ChallengeDefinition(
    id: 'score.10000',
    title: 'Reach 10000 points',
    kind: ChallengeKind.score,
    target: 10000,
    rewardCoins: 120,
  ),
  ChallengeDefinition(
    id: 'score.20000',
    title: 'Reach 20000 points',
    kind: ChallengeKind.score,
    target: 20000,
    rewardCoins: 200,
  ),
  ChallengeDefinition(
    id: 'score.35000',
    title: 'Reach 35000 points',
    kind: ChallengeKind.score,
    target: 35000,
    rewardCoins: 320,
  ),
  ChallengeDefinition(
    id: 'score.60000',
    title: 'Reach 60000 points',
    kind: ChallengeKind.score,
    target: 60000,
    rewardCoins: 500,
  ),
  ChallengeDefinition(
    id: 'combo.15',
    title: 'Stack 15 in a row without a drop',
    kind: ChallengeKind.combo,
    target: 15,
    rewardCoins: 25,
  ),
  ChallengeDefinition(
    id: 'combo.30',
    title: 'Stack 30 in a row without a drop',
    kind: ChallengeKind.combo,
    target: 30,
    rewardCoins: 50,
  ),
  ChallengeDefinition(
    id: 'combo.60',
    title: 'Stack 60 in a row without a drop',
    kind: ChallengeKind.combo,
    target: 60,
    rewardCoins: 100,
  ),
  ChallengeDefinition(
    id: 'combo.100',
    title: 'Stack 100 in a row without a drop',
    kind: ChallengeKind.combo,
    target: 100,
    rewardCoins: 180,
  ),
  ChallengeDefinition(
    id: 'combo.160',
    title: 'Stack 160 in a row without a drop',
    kind: ChallengeKind.combo,
    target: 160,
    rewardCoins: 350,
  ),
  ChallengeDefinition(
    id: 'clean.10',
    title: 'Stack 10 with no mistakes',
    kind: ChallengeKind.cleanSorts,
    target: 10,
    rewardCoins: 20,
  ),
  ChallengeDefinition(
    id: 'clean.25',
    title: 'Stack 25 with no mistakes',
    kind: ChallengeKind.cleanSorts,
    target: 25,
    rewardCoins: 40,
  ),
  ChallengeDefinition(
    id: 'clean.50',
    title: 'Stack 50 with no mistakes',
    kind: ChallengeKind.cleanSorts,
    target: 50,
    rewardCoins: 80,
  ),
  ChallengeDefinition(
    id: 'clean.90',
    title: 'Stack 90 with no mistakes',
    kind: ChallengeKind.cleanSorts,
    target: 90,
    rewardCoins: 160,
  ),
  ChallengeDefinition(
    id: 'stacked.30',
    title: 'Stack 30 parcels in one round',
    kind: ChallengeKind.objectsSorted,
    target: 30,
    rewardCoins: 30,
  ),
  ChallengeDefinition(
    id: 'stacked.60',
    title: 'Stack 60 parcels in one round',
    kind: ChallengeKind.objectsSorted,
    target: 60,
    rewardCoins: 60,
  ),
  ChallengeDefinition(
    id: 'stacked.100',
    title: 'Stack 100 parcels in one round',
    kind: ChallengeKind.objectsSorted,
    target: 100,
    rewardCoins: 110,
  ),
  ChallengeDefinition(
    id: 'stacked.150',
    title: 'Stack 150 parcels in one round',
    kind: ChallengeKind.objectsSorted,
    target: 150,
    rewardCoins: 200,
  ),
  ChallengeDefinition(
    id: 'stacked.220',
    title: 'Stack 220 parcels in one round',
    kind: ChallengeKind.objectsSorted,
    target: 220,
    rewardCoins: 350,
  ),
  ChallengeDefinition(
    id: 'within.1500.60',
    title: 'Score 1500 within 60 seconds',
    kind: ChallengeKind.scoreWithin,
    target: 1500,
    rewardCoins: 40,
    withinSeconds: 60,
  ),
  ChallengeDefinition(
    id: 'within.4000.120',
    title: 'Score 4000 within 120 seconds',
    kind: ChallengeKind.scoreWithin,
    target: 4000,
    rewardCoins: 90,
    withinSeconds: 120,
  ),
  ChallengeDefinition(
    id: 'within.9000.180',
    title: 'Score 9000 within 180 seconds',
    kind: ChallengeKind.scoreWithin,
    target: 9000,
    rewardCoins: 180,
    withinSeconds: 180,
  ),
  ChallengeDefinition(
    id: 'careful.2500',
    title: 'Score 2500 with at most 1 mistake',
    kind: ChallengeKind.scoreWithMistakes,
    target: 2500,
    rewardCoins: 60,
    maxMistakes: 1,
  ),
  ChallengeDefinition(
    id: 'flawless.5000',
    title: 'Score 5000 with no mistakes',
    kind: ChallengeKind.scoreWithMistakes,
    target: 5000,
    rewardCoins: 150,
    maxMistakes: 0,
  ),
  ChallengeDefinition(
    id: 'games.1',
    title: 'Finish a round',
    kind: ChallengeKind.gamesPlayed,
    target: 1,
    rewardCoins: 10,
  ),
  ChallengeDefinition(
    id: 'games.25',
    title: 'Finish 25 rounds',
    kind: ChallengeKind.gamesPlayed,
    target: 25,
    rewardCoins: 60,
  ),
  ChallengeDefinition(
    id: 'games.100',
    title: 'Finish 100 rounds',
    kind: ChallengeKind.gamesPlayed,
    target: 100,
    rewardCoins: 150,
  ),
  ChallengeDefinition(
    id: 'games.300',
    title: 'Finish 300 rounds',
    kind: ChallengeKind.gamesPlayed,
    target: 300,
    rewardCoins: 300,
  ),
  ChallengeDefinition(
    id: 'perfect.10',
    title: 'Make 10 perfect drops in one round',
    kind: ChallengeKind.perfectSorts,
    target: 10,
    rewardCoins: 30,
  ),
  ChallengeDefinition(
    id: 'perfect.30',
    title: 'Make 30 perfect drops in one round',
    kind: ChallengeKind.perfectSorts,
    target: 30,
    rewardCoins: 80,
  ),
  ChallengeDefinition(
    id: 'perfect.60',
    title: 'Make 60 perfect drops in one round',
    kind: ChallengeKind.perfectSorts,
    target: 60,
    rewardCoins: 200,
  ),
  ChallengeDefinition(
    id: 'fragile.3',
    title: 'Land 3 fragile parcels in one round',
    kind: ChallengeKind.bombsDodged,
    target: 3,
    rewardCoins: 40,
  ),
  ChallengeDefinition(
    id: 'fragile.6',
    title: 'Land 6 fragile parcels in one round',
    kind: ChallengeKind.bombsDodged,
    target: 6,
    rewardCoins: 90,
  ),
  ChallengeDefinition(
    id: 'fragile.12',
    title: 'Land 12 fragile parcels in one round',
    kind: ChallengeKind.bombsDodged,
    target: 12,
    rewardCoins: 200,
  ),
  ChallengeDefinition(
    id: 'fever.2',
    title: 'Reach fever 2 times in one round',
    kind: ChallengeKind.fevers,
    target: 2,
    rewardCoins: 40,
  ),
  ChallengeDefinition(
    id: 'fever.5',
    title: 'Reach fever 5 times in one round',
    kind: ChallengeKind.fevers,
    target: 5,
    rewardCoins: 100,
  ),
  ChallengeDefinition(
    id: 'fever.10',
    title: 'Reach fever 10 times in one round',
    kind: ChallengeKind.fevers,
    target: 10,
    rewardCoins: 250,
  ),
  ChallengeDefinition(
    id: 'survive.45',
    title: 'Last 45 seconds in one round',
    kind: ChallengeKind.surviveSeconds,
    target: 45,
    rewardCoins: 20,
  ),
  ChallengeDefinition(
    id: 'survive.90',
    title: 'Last 90 seconds in one round',
    kind: ChallengeKind.surviveSeconds,
    target: 90,
    rewardCoins: 50,
  ),
  ChallengeDefinition(
    id: 'survive.180',
    title: 'Last 3 minutes in one round',
    kind: ChallengeKind.surviveSeconds,
    target: 180,
    rewardCoins: 140,
  ),
  ChallengeDefinition(
    id: 'survive.300',
    title: 'Last 5 minutes in one round',
    kind: ChallengeKind.surviveSeconds,
    target: 300,
    rewardCoins: 300,
  ),
];

ChallengeDefinition? challengeById(String id) {
  for (final ChallengeDefinition challenge in challengeCatalog) {
    if (challenge.id == id) {
      return challenge;
    }
  }
  return null;
}

bool challengeMet(
  ChallengeDefinition challenge,
  RoundResult result, {
  required int totalGames,
}) {
  return switch (challenge.kind) {
    ChallengeKind.score => result.score >= challenge.target,
    ChallengeKind.combo => result.bestCombo >= challenge.target,
    ChallengeKind.cleanSorts => result.bestCleanStreak >= challenge.target,
    ChallengeKind.objectsSorted => result.objectsSorted >= challenge.target,
    ChallengeKind.scoreWithin => result.reachedScoreWithin(
      challenge.target,
      challenge.withinSeconds ?? 0,
    ),
    ChallengeKind.scoreWithMistakes =>
      result.score >= challenge.target &&
          result.mistakes <= (challenge.maxMistakes ?? 0),
    ChallengeKind.gamesPlayed => totalGames >= challenge.target,
    ChallengeKind.perfectSorts => result.perfectSorts >= challenge.target,
    ChallengeKind.bombsDodged => result.bombsDodged >= challenge.target,
    ChallengeKind.fevers => result.feversReached >= challenge.target,
    ChallengeKind.surviveSeconds => result.durationSeconds >= challenge.target,
  };
}

/// Ids in [challengeCatalog] order that are newly met and not in [already].
List<String> newlyCompletedChallenges({
  required RoundResult result,
  required int totalGames,
  required Iterable<String> already,
}) {
  final Set<String> done = Set<String>.of(already);
  final List<String> fresh = <String>[];
  for (final ChallengeDefinition challenge in challengeCatalog) {
    if (done.contains(challenge.id)) {
      continue;
    }
    if (challengeMet(challenge, result, totalGames: totalGames)) {
      fresh.add(challenge.id);
    }
  }
  return fresh;
}
