import 'package:bishop/bishop.dart' as bp;
import 'package:squares/squares.dart';

/// UI-level dense coordinate & piece-symbol helpers on Bishop's [bp.Move].
extension SquaresMoveExtension on bp.Move {
  /// The dense origin square (`0 .. numSquares - 1`), [Squares.hand], or
  /// [Squares.invalid].
  int denseFrom(bp.BuiltVariant variant) {
    if (from.isHand) return Squares.hand;
    if (from.isInvalid) return Squares.invalid;
    return variant.boardSize.denseIndex(from);
  }

  /// The dense destination square (`0 .. numSquares - 1`) or [Squares.invalid],
  /// respecting [bp.CastlingOptions.useRookAsTarget] for castling input.
  int denseTo(bp.BuiltVariant variant) {
    final size = variant.boardSize;
    return switch (this) {
      bp.GatingMove(:final child)
          when child.castling && variant.castlingOptions.useRookAsTarget =>
        size.denseIndex(child.castlingPieceSquare!),
      bp.StandardMove(:final castling, :final castlingPieceSquare)
          when castling && variant.castlingOptions.useRookAsTarget =>
        size.denseIndex(castlingPieceSquare!),
      _ when to.isInvalid => Squares.invalid,
      _ => size.denseIndex(to),
    };
  }

  /// Lowercase symbol of the promotion piece, or null if not a promotion.
  String? promoSymbol(bp.BuiltVariant variant) =>
      promotion ? variant.pieces[promoPiece!.value].symbol.toLowerCase() : null;

  /// Whether this is a flexible gating move (shows a gating piece selector).
  bool isFlexGate(bp.BuiltVariant variant) =>
      this is bp.GatingMove && variant.gatingMode != .fixed;

  /// Lowercase symbol of the dropped or flex-gated piece, or null.
  String? dropSymbol(bp.BuiltVariant variant) {
    if (this is bp.GatingMove && variant.gatingMode == .fixed) return null;
    if (dropPiece == null) return null;
    return variant.pieces[dropPiece!.value].symbol.toLowerCase();
  }

  /// Dense gating square for flex-gating moves, or null otherwise.
  int? denseGatingSquare(bp.BuiltVariant variant) {
    if (!isFlexGate(variant)) return null;
    final gating = this as bp.GatingMove;
    final size = variant.boardSize;
    if (gating.child.castling && gating.dropOnRookSquare) {
      return size.denseIndex(gating.child.castlingPieceSquare!);
    }
    return size.denseIndex(from);
  }

  /// The dense square where a dropped or flex-gated piece will be placed, or
  /// null if this move does not drop/flex-gate a piece.
  int? denseDropSquare(bp.BuiltVariant variant) {
    if (dropSymbol(variant) == null) return null;
    if (isFlexGate(variant)) {
      return denseGatingSquare(variant) ?? denseFrom(variant);
    }
    return denseTo(variant);
  }
}

extension SquaresMoveListExtension on Iterable<bp.Move> {
  /// All moves that involve a promotion.
  List<bp.Move> get promoMoves => where((e) => e.promotion).toList();

  /// All moves that involve flex gating.
  List<bp.Move> gatingMoves(bp.BuiltVariant variant) =>
      where((e) => e.isFlexGate(variant)).toList();

  /// All moves that involve a hand drop.
  List<bp.Move> get handDropMoves => where((e) => e.handDrop).toList();

  /// All moves from dense [square].
  List<bp.Move> fromDense(int square, bp.BuiltVariant variant) =>
      where((e) => e.denseFrom(variant) == square).toList();

  /// All moves to dense [square].
  List<bp.Move> toDense(int square, bp.BuiltVariant variant) =>
      where((e) => e.denseTo(variant) == square).toList();

  /// All moves with the drop/gate piece symbol [piece].
  List<bp.Move> withPieceSymbol(String? piece, bp.BuiltVariant variant) =>
      where(
        (e) => e.dropSymbol(variant)?.toLowerCase() == piece?.toLowerCase(),
      ).toList();

  /// All moves with the promo piece symbol [piece].
  List<bp.Move> withPromoSymbol(String? piece, bp.BuiltVariant variant) =>
      where(
        (e) => e.promoSymbol(variant)?.toLowerCase() == piece?.toLowerCase(),
      ).toList();

  /// Resolves a [premove] (generated on the opponent's turn) against this
  /// iterable of legal moves for the current position, returning the matching
  /// legal [bp.Move] or null if the premove is no longer legal.
  bp.Move? resolvePremove(bp.Move premove) {
    return where((m) {
      if (m.from != premove.from ||
          m.to != premove.to ||
          m.promoPiece != premove.promoPiece ||
          m.dropPiece != premove.dropPiece ||
          m.castling != premove.castling) {
        return false;
      }
      if (premove is bp.GatingMove && m is bp.GatingMove) {
        return m.dropOnRookSquare == premove.dropOnRookSquare;
      }
      if (premove is bp.StandardMove &&
          m is bp.StandardMove &&
          premove.castling) {
        return m.castlingPieceSquare == premove.castlingPieceSquare;
      }
      return m.runtimeType == premove.runtimeType;
    }).firstOrNull;
  }

  /// Gets the best promotion move according to [pieceHierarchy].
  /// Returns null if no appropriate move is found.
  /// If [strict] is true, pieces outside of [pieceHierarchy] won't be considered.
  bp.Move? bestPromo(
    bp.BuiltVariant variant,
    List<String> pieceHierarchy, [
    bool strict = false,
  ]) {
    final promos = promoMoves;
    for (String p in pieceHierarchy) {
      final m = promos
          .where((e) => e.promoSymbol(variant) == p.toLowerCase())
          .firstOrNull;
      if (m != null) return m;
    }
    return (promos.isNotEmpty && !strict) ? promos.first : null;
  }
}
