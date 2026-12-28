import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:postpop/rules/difficulty.dart';
import 'package:postpop/rules/object_color.dart';
import 'package:postpop/rules/round.dart';
import 'package:postpop/rules/round_config.dart';
import 'package:postpop/rules/round_event.dart';

/// A round with no novelties, so each test sees only what it sets up.
Round quiet({
  List<DifficultyStep> steps = const <DifficultyStep>[],
  int seed = 1,
}) {
  return Round(
    config: RoundConfig(noveltyGap: 0, difficultySteps: steps),
    random: Random(seed),
  )..begin();
}

void main() {
  test('a round starts with 3 lives, a parcel on the crane and no tower', () {
    final Round round = quiet();
    expect(round.lives, 3);
    expect(round.score, 0);
    expect(round.height, 0);
    expect(round.hanging, isNotNull);
    expect(round.hanging!.width, round.config.startWidth);
    expect(round.status, RoundStatus.playing);
  });

  test('a perfect drop snaps to the center and scores the bonus', () {
    final Round round = quiet();
    expect(round.landAt(0.01), isTrue);
    expect(round.height, 1);
    expect(round.lastEvent, RoundEvent.placed);
    expect(round.lastEventPerfect, isTrue);
    expect(round.tower.last.x, closeTo(0.5, 1e-9));
    expect(round.tower.last.width, round.config.startWidth);
    expect(round.score, 20);
    expect(round.perfectSorts, 1);
  });

  test('an off-center drop cuts the overhang and the next parcel matches', () {
    final Round round = quiet();
    round.landAt(0.1);
    expect(round.lastEventPerfect, isFalse);
    expect(round.tower.last.width, closeTo(0.3, 1e-9));
    expect(round.tower.last.x, closeTo(0.55, 1e-9));
    expect(round.lastPiece, isNotNull);
    expect(round.lastPiece!.width, closeTo(0.1, 1e-9));
    expect(round.hanging!.width, closeTo(0.3, 1e-9));
    expect(round.score, 10);
    expect(round.lives, 3);
  });

  test('missing the tower costs a life and sets a wide pallet', () {
    final Round round = quiet();
    round.landAt(0.25);
    round.landAt(0.1);
    expect(round.tower.last.width, closeTo(0.05, 1e-9));
    round.landAt(0.2);
    expect(round.lives, 2);
    expect(round.lastEvent, RoundEvent.miss);
    expect(round.combo, 0);
    expect(round.tower.last.pallet, isTrue);
    expect(
      round.tower.last.width,
      closeTo(round.config.startWidth * round.config.palletShare, 1e-9),
    );
    expect(round.objectsSorted, 2);
  });

  test('the third lost life ends the round', () {
    final Round round = quiet();
    round.landAt(0.9);
    round.landAt(0.9);
    expect(round.isGameOver, isFalse);
    round.landAt(0.9);
    expect(round.isGameOver, isTrue);
    expect(round.lastEvent, RoundEvent.gameOver);
    expect(round.landAt(0), isFalse);
    expect(round.toResult().livesLostToMisses, 3);
  });

  test('continuing gives one life back and a fresh pallet, once', () {
    final Round round = quiet();
    for (var i = 0; i < 3; i++) {
      round.landAt(0.9);
    }
    expect(round.continueOnce(), isTrue);
    expect(round.lives, 1);
    expect(round.hanging, isNotNull);
    expect(round.tower.last.pallet, isTrue);
    round.landAt(0.9);
    expect(round.continueOnce(), isFalse);
  });

  test('a fragile parcel breaks off-center and scores when centered', () {
    final Round round = quiet();
    round.landAt(0.15, kind: ObjectKind.fragile);
    expect(round.lastEvent, RoundEvent.broken);
    expect(round.lives, 2);
    expect(round.toResult().livesLostToBombs, 1);

    round.landAt(0.0, kind: ObjectKind.fragile);
    expect(round.lastEvent, RoundEvent.placed);
    expect(round.bombsDodged, 1);
    expect(round.score, 20 + round.config.dodgePoints);
  });

  test('golden mail doubles and a tip parcel drops a coin', () {
    final Round round = quiet();
    round.landAt(0.1, kind: ObjectKind.golden);
    expect(round.score, 20);
    round.landAt(0.1, kind: ObjectKind.coin);
    expect(round.coinsCollected, 1);
  });

  test('three perfects in a row grow the parcel back, five start a fever', () {
    final Round round = quiet();
    round.landAt(0.1);
    final double trimmed = round.topWidth;
    round.landAt(0);
    round.landAt(0);
    expect(round.lastEventGrew, isFalse);
    round.landAt(0);
    expect(round.lastEventGrew, isTrue);
    expect(round.topWidth, closeTo(trimmed + round.config.growAmount, 1e-9));
    round.landAt(0);
    expect(round.feverActive, isFalse);
    round.landAt(0);
    expect(round.feverActive, isTrue);
    expect(round.feversReached, 1);
  });

  test('a drop falls for a moment, then lands', () {
    final Round round = quiet();
    expect(round.drop(), isTrue);
    expect(round.hanging, isNull);
    expect(round.drop(), isFalse);
    round.tick(round.config.dropSeconds / 2);
    expect(round.falling, isNotNull);
    expect(round.height, 0);
    round.tick(round.config.dropSeconds);
    expect(round.falling, isNull);
    expect(round.eventSerial, 1);
    expect(round.hanging, isNotNull);
  });

  test('a heavy parcel drops faster', () {
    final Round round = quiet();
    round.landAt(0);
    // Make the next one heavy by hand.
    round.landAt(0, kind: ObjectKind.heavy);
    expect(round.lastEventKind, ObjectKind.heavy);
    expect(round.config.heavyDrop, lessThan(1));
  });

  test('pause freezes the crane and nothing lands', () {
    final Round round = quiet();
    final double phase = round.swingPhase;
    expect(round.pause(), isTrue);
    round.tick(1);
    expect(round.swingPhase, phase);
    expect(round.drop(), isFalse);
    expect(round.resume(), isTrue);
    round.tick(0.1);
    expect(round.swingPhase, isNot(phase));
  });

  test('the swing keeps speeding up with no ceiling', () {
    final Round round = quiet();
    final double start = round.swingRate;
    for (var i = 0; i < 600 * 60; i++) {
      round.tick(1 / 60);
    }
    expect(round.swingRate, greaterThan(start * 4));
  });

  test('novelties arrive one at a time and only the first ever stops play', () {
    final Round round = Round(
      config: const RoundConfig(
        difficultySteps: <DifficultyStep>[
          DifficultyStep(atSeconds: 1, unlock: ObjectKind.coin),
          DifficultyStep(atSeconds: 1, wind: true),
        ],
      ),
      knownNovelties: <String>{'wind'},
    )..begin();
    round.tick(1.01);
    expect(round.lastUnlock, RoundUnlock.kind);
    expect(round.lastUnlockAnnounced, isTrue);
    expect(round.frozen, isTrue);
    expect(round.windActive, isFalse);
    for (var i = 0; i < 60 * 12; i++) {
      round.tick(1 / 60);
    }
    expect(round.windActive, isTrue);
    expect(round.lastUnlock, RoundUnlock.wind);
    expect(round.lastUnlockAnnounced, isFalse);
  });

  test('the default ramp brings each novelty once, in order', () {
    final List<String> keys = <String>[];
    final Round round = Round(random: Random(3))..begin();
    var seen = 0;
    for (var i = 0; i < 60 * 260 && !round.isGameOver; i++) {
      round.tick(1 / 60);
      if (round.unlockSerial != seen) {
        seen = round.unlockSerial;
        keys.add(round.lastUnlockKey!);
      }
      // Keep the tower alive: drop dead center.
      if (round.hanging != null) {
        round.landAt(0);
      }
    }
    expect(keys, <String>[
      'kind_coin',
      'kind_golden',
      'wind',
      'kind_fragile',
      'kind_heavy',
      'sway',
    ]);
  });

  test('restart clears the tower, score and lives', () {
    final Round round = quiet();
    round.landAt(0);
    round.landAt(0.9);
    round.restart();
    expect(round.height, 0);
    expect(round.score, 0);
    expect(round.lives, 3);
    expect(round.hanging, isNotNull);
  });

  test('a color mission counts parcels of that color', () {
    final Round round = quiet();
    round.landAt(0, color: ObjectColor.green);
    round.landAt(0, color: ObjectColor.green);
    expect(round.sortedOf(ObjectColor.green), 2);
    expect(round.toResult().sortedByColor[ObjectColor.green.index], 2);
  });
}
