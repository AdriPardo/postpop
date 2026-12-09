import 'package:postpop/rules/object_color.dart';

/// One parcel: hanging from the crane, falling, or part of the tower.
///
/// [x] is the center and [width] the size, both as fractions of the
/// playfield width. A tower parcel's [x] is in tower coordinates: add
/// `Round.towerShift` to get where it stands now.
class Parcel {
  Parcel({
    required this.id,
    required this.color,
    required this.width,
    this.kind = ObjectKind.normal,
    this.x = 0.5,
    this.pallet = false,
  });

  final int id;

  /// A wooden pallet the crane sets down after a lost life, so the player
  /// rebuilds on a wide base. Not a scored parcel.
  final bool pallet;
  final ObjectColor color;
  final ObjectKind kind;
  double width;
  double x;

  double get left => x - width / 2;
  double get right => x + width / 2;
}

/// A piece cut off a parcel, or a whole parcel that missed, on its way down.
/// Only drawn; the rules forget it at once.
class FallingPiece {
  const FallingPiece({
    required this.x,
    required this.width,
    required this.floor,
    required this.color,
    required this.kind,
  });

  /// Center and width in playfield widths, already including the sway.
  final double x;
  final double width;

  /// The floor it fell from, counted from the dock (0).
  final int floor;
  final ObjectColor color;
  final ObjectKind kind;
}
