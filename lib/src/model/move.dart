import 'package:squares/squares.dart';

/// A representation of a move. [from] and [to] are square indices.
/// [promo] and [piece] (both optional) are uppercase single character piece symbols.
/// [from] can also be [hand] (-2), for drops originating off the board.
class Move {
  /// The board location this move starts from.
  final int from;

  /// The board location this move ends at.
  final int to;

  /// The piece type that is being promoted to.
  final String? promo;

  /// The piece type that is being dropped/gated.
  final String? piece;

  /// In most cases, gated pieces will be placed on the [from] square, but there
  /// are some situations where there are other possibilities, e.g. in Seirawan
  /// chess during castling, a piece can gate on either the rook or the king square.
  final int? gatingSquare;

  /// Whether this is a promotion move.
  bool get promotion => promo != null;

  /// Whether this is a drop move (any type, including gating).
  bool get drop => piece != null;

  /// Whether this is a drop move where the piece came from the hand to an empty
  /// square, e.g. the drops in Crazyhouse.
  bool get handDrop => drop && from == Squares.hand;

  /// Whether this is a gated drop, e.g. the drops in Seirawan chess.
  bool get gate => drop && from >= 0;

  /// The square that a dropped piece will be placed on, taking into account
  /// all types of drops.
  int? get dropSquare => !drop
      ? null
      : gate
          ? (gatingSquare ?? from)
          : to;

  Move({
    required this.from,
    required this.to,
    this.promo,
    this.piece,
    this.gatingSquare,
  }) {
    if (from == Squares.hand) {
      assert(piece != null, 'Drop moves require a piece');
    }
  }

  /// Provides the most basic algebraic form of the move.
  /// This is not entirely descriptive, and doesn't provide information on promo
  /// or gated pieces, for example.
  /// Use `Game.toAlgebraic` in almost every situation.
  String algebraic([BoardSize size = const BoardSize(8, 8)]) {
    String fromStr = from == Squares.hand ? '@' : size.squareName(from);
    String toStr = size.squareName(to);
    return '$fromStr$toStr';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Move &&
          from == other.from &&
          to == other.to &&
          promo == other.promo &&
          piece == other.piece &&
          gatingSquare == other.gatingSquare;

  @override
  int get hashCode => Object.hash(from, to, promo, piece, gatingSquare);

  @override
  String toString() =>
      '$from-$to${promo != null ? '[$promo]' : ''}${piece != null ? '[$piece]' : ''}';
}

/// Used for dragging pieces.
class PartialMove {
  final int from;
  final String piece;

  bool get drop => from == Squares.hand;

  const PartialMove({required this.from, required this.piece});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PartialMove && from == other.from && piece == other.piece;

  @override
  int get hashCode => Object.hash(from, piece);

  @override
  String toString() => 'PartialMove($from, $piece)';
}
