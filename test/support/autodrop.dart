import 'package:postpop/game/postpop_playfield.dart';
import 'package:postpop/rules/round.dart';

/// Plays [seconds] of a round without painting, dropping each parcel as it
/// swings over the top of the tower (allowing for the wind), so the tower
/// grows with mostly perfect drops.
void autoplay(PostPopPlayfield game, double seconds, {double step = 0.02}) {
  for (double t = 0; t < seconds; t += step) {
    game.update(step);
    autoDrop(game.round, step);
  }
}

/// Drops the hanging parcel of [round] when it is over the target.
void autoDrop(Round round, double step) {
  if (round.hanging == null || round.frozen) {
    return;
  }
  final double target = round.topX - round.wind * round.config.dropSeconds;
  final double band =
      round.swingRate * round.config.swingAmplitude * step * 0.6 + 0.004;
  if ((round.hangingX - target).abs() < band) {
    round.drop();
  }
}
