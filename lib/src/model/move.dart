import 'package:bishop/bishop.dart' as bp;
import 'package:squares/squares.dart';

/// A UI-level representation of a move on a dense board grid.
/// [from] and [to] are dense square indices (`0 .. numSquares - 1`), or
/// [Squares.hand] (`-2`) for hand drops / [Squares.invalid] (`-1`) for pass moves.
/// [promo] and [piece] (both optional) are single-character piece symbols.
class const BoardMove({
  /// The board location this move starts from.
  required final int from,

  /// The board location this move ends at.
  required final int to,

  /// The piece type that is being promoted to.
  final String? promo,

  /// The piece type that is being dropped/gated.
  final String? piece,

  /// In most cases, gated pieces will be placed on the [from] square, but there
  /// are some situations where there are other possibilities, e.g. in Seirawan
  /// chess during castling, a piece can gate on either the rook or the king square.
  final int? gatingSquare,

  /// Whether this is a pass move (no piece moves, turn simply passes).
  final bool pass = false,

  /// Optional reference to the underlying Bishop move this was derived from,
  /// enabling O(1) execution without regenerating legal moves when [stateHash]
  /// matches the current position.
  final bp.Move? bishopMove,

  /// Zobrist hash of the Bishop state for which [bishopMove] was generated as
  /// a legal move. Ensures stale moves and premoves are always re-validated
  /// against the current position instead of executing a stale [bishopMove].
  final int? stateHash,
}) {
  this
    : assert(
        from != Squares.hand || piece != null,
        'Drop moves require a piece',
      );

  /// Creates a [BoardMove] directly from a Bishop [move] and [variant] in O(1),
  /// without algebraic string round-tripping.
  ///
  /// Pass [stateHash] only when [move] was generated as a legal move for that
  /// exact position (never for premoves).
  factory fromBishop(
    bp.Move move,
    bp.BuiltVariant variant, {
    int? stateHash,
  }) {
    final size = variant.boardSize;

    String pieceSymbol(bp.PieceKind kind) =>
        variant.pieces[kind.value].symbol.toLowerCase();
    int toSquare(bp.StandardMove m) =>
        (m.castling && variant.castlingOptions.useRookAsTarget)
        ? size.denseIndex(m.castlingPieceSquare!)
        : size.denseIndex(m.to);

    return switch (move) {
      bp.PassMove() => BoardMove(
        from: Squares.invalid,
        to: Squares.invalid,
        pass: true,
        bishopMove: move,
        stateHash: stateHash,
      ),
      bp.DropMove(:final to, :final piece) => BoardMove(
        from: Squares.hand,
        to: size.denseIndex(to),
        piece: pieceSymbol(piece),
        bishopMove: move,
        stateHash: stateHash,
      ),
      bp.GatingMove(:final child, :final dropPiece, :final dropOnRookSquare) =>
        BoardMove(
          from: size.denseIndex(move.from),
          to: toSquare(child),
          promo: child.promotion ? pieceSymbol(child.promoPiece!) : null,
          piece: variant.gatingMode == .fixed ? null : pieceSymbol(dropPiece),
          gatingSquare: variant.gatingMode == .fixed
              ? null
              : (child.castling && dropOnRookSquare)
              ? size.denseIndex(child.castlingPieceSquare!)
              : size.denseIndex(move.from),
          bishopMove: move,
          stateHash: stateHash,
        ),
      bp.StandardMove() => BoardMove(
        from: move.from.isHand ? Squares.hand : size.denseIndex(move.from),
        to: toSquare(move),
        promo: move.promotion ? pieceSymbol(move.promoPiece!) : null,
        piece: move.dropPiece != null ? pieceSymbol(move.dropPiece!) : null,
        bishopMove: move,
        stateHash: stateHash,
      ),
      _ => BoardMove(
        from: move.from.isHand
            ? Squares.hand
            : (move.from.isInvalid
                  ? Squares.invalid
                  : size.denseIndex(move.from)),
        to: move.to.isInvalid ? Squares.invalid : size.denseIndex(move.to),
        bishopMove: move,
        stateHash: stateHash,
      ),
    };
  }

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

  /// Provides the most basic algebraic form of the move.
  /// This is not entirely descriptive, and doesn't provide information on promo
  /// or gated pieces, for example.
  /// Use `size.moveToAlgebraic` or `Game.toAlgebraic` for full notation.
  String algebraic([BoardSize size = .standard]) {
    if (pass) return 'pass';
    String fromStr = from == Squares.hand ? '@' : size.denseSquareName(from);
    String toStr = size.denseSquareName(to);
    return '$fromStr$toStr';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoardMove &&
          from == other.from &&
          to == other.to &&
          promo == other.promo &&
          piece == other.piece &&
          gatingSquare == other.gatingSquare &&
          pass == other.pass;

  @override
  int get hashCode => Object.hash(from, to, promo, piece, gatingSquare, pass);

  @override
  String toString() => pass
      ? 'pass'
      : '$from-$to${promo != null ? '[$promo]' : ''}${piece != null ? '[$piece]' : ''}';
}

/// Used for dragging pieces.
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
