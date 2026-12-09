import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:postpop/progression/clock.dart';
import 'package:postpop/progression/cosmetics.dart';
import 'package:postpop/progression/levels.dart';
import 'package:postpop/progression/missions.dart';
import 'package:postpop/progression/player_progress.dart';
import 'package:postpop/progression/player_save.dart';
import 'package:postpop/progression/shop.dart';
import 'package:postpop/rules/object_color.dart';
import 'package:postpop/rules/round.dart';

void main() {
  group('levels and missions', () {
    test('experience raises the level and grants each reward once', () {
      const LevelCurve curve = LevelCurve();
      expect(curve.levelFor(0), 1);
      expect(curve.levelFor(curve.costOf(1)), 2);
      expect(curve.xpIntoLevel(curve.costOf(1) + 5), 5);
      expect(rewardForLevel(3).cosmetics, contains(CosmeticIds.themeNoir));

      final PlayerProgress progress = PlayerProgress(
        clock: FixedClock(DateTime(2026, 12, 2, 10)),
      );
      final Round round = Round(random: Random(1))..begin();
      for (var i = 0; i < 40; i++) {
        round.landAt(0, color: ObjectColor.red);
      }
      for (var i = 0; i < 3; i++) {
        round.landAt(0.9);
      }
      final RoundSettlement settlement = progress.finish(round);
      expect(settlement.xpGained, greaterThan(0));
      expect(
        settlement.levelAfter,
        greaterThanOrEqualTo(settlement.levelBefore),
      );
      expect(progress.save.levelRewardsClaimed, progress.level);
      if (progress.level >= 3) {
        expect(progress.save.owns(CosmeticIds.themeNoir), isTrue);
      }
    });

    test('daily missions are the same for a date and track progress', () {
      expect(missionsFor('2026-12-02').length, 3);
      expect(
        missionsFor('2026-12-02').map((MissionDefinition m) => m.kind),
        missionsFor('2026-12-02').map((MissionDefinition m) => m.kind),
      );
      final FixedClock clock = FixedClock(DateTime(2026, 12, 2, 10));
      final PlayerProgress progress = PlayerProgress(clock: clock);
      expect(
        progress.missions().every((MissionStatus m) => m.progress == 0),
        isTrue,
      );
      for (var r = 0; r < 6; r++) {
        final Round round = Round(random: Random(1))..begin();
        for (var i = 0; i < 30; i++) {
          round.landAt(0, color: ObjectColor.values[i % 3]);
        }
        for (var i = 0; i < 3; i++) {
          round.landAt(0.9);
        }
        progress.finish(round);
      }
      final MissionStatus easy = progress.missions().first;
      expect(easy.complete, isTrue);
      final int before = progress.save.coins;
      expect(progress.claimMission(0), easy.definition.rewardCoins);
      expect(progress.save.coins, before + easy.definition.rewardCoins);
      expect(progress.claimMission(0), 0);

      clock.instant = DateTime(2026, 12, 3, 10);
      expect(progress.missions().first.progress, 0);
    });

    test('boosters can be bought with coins', () {
      final PlayerSave save = const PlayerSave.initial().copyWith(coins: 250);
      final ShopResult life = buyBooster(save, BoosterItem.secondChance);
      expect(life.purchased, isTrue);
      expect(life.save.secondChanceCharges, 2);
      expect(life.save.coins, 250 - boosterPrice(BoosterItem.secondChance));
      expect(
        buyBooster(life.save, BoosterItem.secondChance).purchased,
        isFalse,
      );
    });

    test('the seventh streak day grants boosters', () {
      final FixedClock clock = FixedClock(DateTime(2026, 12, 1, 9));
      final PlayerProgress progress = PlayerProgress(clock: clock);
      for (var d = 0; d < 7; d++) {
        clock.instant = DateTime(2026, 12, 1 + d, 9);
        progress.claimDaily();
      }
      expect(progress.save.dailyStreak, 7);
      expect(progress.lastDailyGaveBoosters, isTrue);
      expect(progress.save.secondChanceCharges, 2);
    });

    test('version 2 saves migrate to version 3 defaults', () {
      final PlayerSave save = PlayerSave.decode(
        '{"saveVersion": 2, "coins": 12, "bestScore": 300}',
      );
      expect(save.migrated, isTrue);
      expect(save.coins, 12);
      expect(save.xp, 0);
      expect(save.hapticsOn, isTrue);
      expect(PlayerSave.decode(save.encode()).bestScore, 300);
    });
  });

  test('each in-round explanation shows only the first time, across saves', () {
    final PlayerProgress progress = PlayerProgress();
    expect(progress.firstTimeTip('kind_bomb'), isTrue);
    expect(progress.firstTimeTip('kind_bomb'), isFalse);
    expect(progress.firstTimeTip('kind_wild'), isTrue);

    final PlayerSave reloaded = PlayerSave.decode(progress.save.encode());
    expect(reloaded.seenTips, <String>['kind_bomb', 'kind_wild']);
    final PlayerProgress later = PlayerProgress(initial: reloaded);
    expect(later.firstTimeTip('kind_bomb'), isFalse);
    expect(later.firstTimeTip('kind_coin'), isTrue);
  });
}
