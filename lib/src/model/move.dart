import 'package:squares/squares.dart';

/// Used for dragging pieces on the board or from a [HandWidget].
class const PartialMove({
  required final int from,
  required final String piece,
}) {
  bool get drop => from == Squares.hand;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PartialMove && from == other.from && piece == other.piece;

  @override
  int get hashCode => Object.hash(from, piece);

  @override
  String toString() => 'PartialMove($from, $piece)';
}
