/// What the latest resolved drop did. A tap that drops nothing does not
/// change it.
///
/// [placed] landed on the tower (see `Round.lastEventPerfect`). [miss] fell
/// past the tower or was trimmed too thin. [broken] is a fragile parcel that
/// landed too far off. [gameOver] is the drop that spent the last life.
enum RoundEvent { none, placed, miss, broken, gameOver }

/// Something new the difficulty schedule just added to the round.
enum RoundUnlock { none, kind, wind, sway }
