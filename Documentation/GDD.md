# POSTPOP — Game design

**Pitch:** a crane swings a parcel over your tower. Tap to drop it. Whatever hangs over the edge falls off, so every drop shapes the next one. Stack the mail as high as you can. One more round.

POSTPOP is a sibling of Tangle. It keeps Tangle's decisions (short portrait rounds, difficulty that arrives one novelty at a time, speed with no ceiling, adaptive difficulty, missions, streaks, leagues, a coin shop with high prices and lots of variety, rewarded ads, IAP, permissions at the splash) with a different mechanic.

## 1. Core loop

1. A parcel hangs from the crane and swings left and right.
2. The player taps anywhere. The parcel drops onto the tower.
3. The overlap stays. The part that hangs over the edge is cut off and falls.
4. The next parcel is as wide as what stayed, so a sloppy drop makes the rest of the round harder.
5. A parcel that misses the tower completely costs a life. At zero lives the round ends.

Rules live in `lib/rules/round.dart` (pure Dart, tested in `test/stack_rules_test.dart`). Tuning lives in `RoundConfig` (`lib/rules/round_config.dart`).

## 2. Scoring

- Each parcel stacked scores `pointsPerCorrect` (10) times the combo multiplier.
- **Perfect:** a drop within `perfectTolerance` (1.8% of the screen) of the tower top snaps into place, keeps its whole width and adds `perfectBonus`.
- **Grow:** every `growEvery` (3) perfects in a row, the parcel grows back by `growAmount`.
- **Combo:** parcels in a row without a drop. Milestones raise the multiplier (x2, x3, x4).
- **Fever:** `feverEvery` (5) perfects in a row double points for `feverSeconds` (6 s).
- The minimum width is `minWidth`; a thinner overlap counts as a miss.

## 3. Lives

- Three lives. A miss or a broken fragile parcel costs one.
- After a lost life the next parcel lands on a wide **pallet** (`palletShare` 75% of the screen), so a single slip never ends the round by itself.
- Continue after game over (rewarded ad or boost): one life back plus a pallet.

## 4. Difficulty

Speed never stops rising: the swing rate is `swingSpeed` × (1 + `speedGrowth` × difficulty seconds), with no cap.

Novelties arrive one at a time on the difficulty clock, at least `noveltyGap` (8 s) apart (`lib/rules/difficulty.dart`):

| Clock | Novelty |
| --- | --- |
| 14 s | Coin parcels (land one to keep the coin) |
| 30 s | Urgent (golden) parcels, worth double |
| 50 s | Wind: pushes the falling parcel sideways, growing slowly |
| 72 s | Fragile parcels: must land within `fragileTolerance`, or they break and cost a life |
| 95 s | Heavy parcels: swing faster and drop faster |
| 125 s | Sway: the whole tower rocks gently |

The first time a player ever meets a novelty, the crane freezes for `unlockFreezeSeconds` and a banner explains it in one line. Later meetings are silent.

Adaptive difficulty (`lib/rules/adaptive_pace.dart`, `lib/progression/skill.dart`) is the same as Tangle: the difficulty clock runs faster for players on form and slower after mistakes; strong players start at a higher comfort speed. Every placement feeds it (`notePlacement`, by how much of the parcel stayed). The daily run uses the fixed schedule.

The first round ever is a tutorial: slower swing, wider perfect window, and the schedule pushed back 20 seconds.

## 5. Modes

- **Endless:** the main mode, with the continue offer.
- **Daily run:** same seed for everyone each day, fixed schedule, own board.

## 6. Meta and economy

Kept from Tangle and re-themed: levels and titles (Intern → Tower legend), about 60 achievements and challenges, 3 daily and 3 weekly missions, 7-day streak with daily rewards, weekly leagues with divisions, global boards, coin boosters (extra life, slow crane), and a shop with skins for parcels (envelopes, boxes, postcards, stamps, gifts), cranes and skies, plus a daily deal. Prices are high on purpose.

## 7. Business model

- Rewarded: one more life before results, double coins on results.
- Interstitial between rounds, by `AdPolicy` (not too often, never right after a rewarded). Remove ads hides interstitials.
- IAP product ids `com.postpopapp.game.<id>`: `remove_ads`, `starter_pack`, `booster_crate`, `coins_small` … `coins_mega`.

## 8. Presentation

Night city sky, a crane rail at the top, colorful parcels with a symbol per color (color-blind friendly), float texts for perfect, fever and coins, debris for cut-off pieces, haptics on land, perfect and miss. Spanish and English.
