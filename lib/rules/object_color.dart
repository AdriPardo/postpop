/// Colors a parcel can have.
///
/// The color is the parcel's look and the target of color missions. It does
/// not change where the parcel may land.
enum ObjectColor { red, blue, yellow, green, purple }

/// What a parcel asks of the player, on top of landing it.
///
/// - [normal]: land it on the tower.
/// - [golden]: urgent mail. Scores double.
/// - [fragile]: must land well centered or it breaks and costs a life.
/// - [heavy]: swings faster and drops faster.
/// - [coin]: a normal parcel that also drops one coin when it lands.
enum ObjectKind { normal, golden, fragile, heavy, coin }
