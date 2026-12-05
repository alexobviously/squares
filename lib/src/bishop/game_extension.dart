import 'package:bishop/bishop.dart' as bp;
import 'package:squares/squares.dart';

/// Optional callback to customise, filter, or extend the default
/// [PieceAnimation]s produced for a Bishop [bp.Game]'s latest move.
typedef MoveAnimationBuilder = List<PieceAnimation> Function(
  bp.Game game,
  List<PieceAnimation> defaults,
);

/// Optional callback to customise, filter, or extend the default
/// [PieceAnimation]s produced for a Bishop [bp.Game]'s latest move.
typedef MoveAnimationBuilder =
    List<PieceAnimation> Function(
      bp.Game game,
      List<PieceAnimation> defaults,
    );

extension SquaresGameExtensions on bp.Game {
  /// Gets the current [SquaresGameState].
  SquaresGameState get gameState => gameOver ? .finished : .playing;

  /// Builds a [BoardState] from the current state of the game in O(1),
  /// using [BoardSize.denseIndex] without algebraic string round-tripping.
  BoardState boardState([Colour? orientation]) => _buildBoardState(orientation);

  BoardState _buildBoardState(
    Colour? orientation, {
    List<PieceAnimation>? animations,
    MoveAnimationBuilder? animationBuilder,
  }) {
    final lastMove = state.move;
    int? lastFrom;
    int? lastTo;

    if (lastMove != null && lastMove is! bp.PassMove) {
      if (lastMove.from.isHand) {
        lastFrom = Squares.hand;
      } else if (lastMove.from.isValid) {
        lastFrom = size.denseIndex(lastMove.from);
      }
      if (lastMove.to.isValid) {
        lastTo = size.denseIndex(lastMove.to);
      }
    }

    int? checkSquare;
    if (inCheck) {
      final royalSq = state.royalSquares[state.turn];
      if (royalSq.isValid) {
        checkSquare = size.denseIndex(royalSq);
      }
    } else if (won && lastTo != null) {
      checkSquare = lastTo;
    }

    final board = boardSymbols();
    final List<PieceAnimation> resolvedAnimations;
    if (animations != null) {
      resolvedAnimations = animations;
    } else {
      final defaults = animationsForLastMove(board);
      resolvedAnimations = animationBuilder != null
          ? animationBuilder(this, defaults)
          : defaults;
    }

    return BoardState(
      board: board,
      lastFrom: lastFrom,
      lastTo: lastTo,
      checkSquare: checkSquare,
      turn: turn,
      orientation: orientation,
      animations: resolvedAnimations,
    );
  }

  /// Computes the default [PieceAnimation]s for the game's latest move.
  List<PieceAnimation> animationsForLastMove([List<String>? board]) =>
      state.move != null && history.length >= 2
      ? _animationsForMove(state.move!, board ?? boardSymbols())
      : const [];

  String _pieceSymbol(bp.SquareContent piece) {
    if (piece.isEmpty) return '';
    final symbol = variant.pieces[piece.kind.value].symbol;
    return piece.colour == bp.Bishop.white
        ? symbol.toUpperCase()
        : symbol.toLowerCase();
  }

  bool get _isExplosive =>
      variant.actions.any((a) => a is bp.ActionExplodeOnCapture);

  int _epSquare(int from, int to) => (from ~/ size.h) * size.h + (to % size.h);

  List<PieceAnimation> _animationsForMove(
    bp.Move move,
    List<String> board,
  ) => switch (move) {
    bp.DropMove(:final to) when to.isValid => [
      DropAnimation(square: size.denseIndex(to)),
    ],
    bp.GatingMove(:final child) => [
      ..._animationsForMove(child, board),
      if (move.denseGatingSquare(variant) case final sq?
          when board[sq].isNotEmpty)
        DropAnimation(square: sq),
    ],
    bp.MultiMove(:final moves) => [
      for (final m in moves) ..._animationsForMove(m, board),
    ],
    bp.StandardMove() when move.from.isValid && move.to.isValid =>
      _standardAnimations(move, board),
    _ => const [],
  };

  List<PieceAnimation> _standardAnimations(
    bp.StandardMove move,
    List<String> board,
  ) {
    final from = size.denseIndex(move.from);
    final to = size.denseIndex(move.to);

    return [
      if (board[to].isNotEmpty) SlideAnimation(from: from, to: to),
      ...switch (move) {
        bp.StandardMove(
          castling: true,
          :final castlingDir?,
          :final castlingPieceSquare?,
        ) =>
          [
            ?_castlingRookAnimation(
              castlingPieceSquare,
              castlingDir,
              to,
              board,
            ),
          ],
        bp.StandardMove(capture: true) when _isExplosive =>
          _explosionAnimations(from, to, move.from, board),
        bp.StandardMove(enPassant: true, :final capturedPiece?)
            when capturedPiece.isNotEmpty =>
          [
            FadeOutAnimation(
              square: _epSquare(from, to),
              piece: _pieceSymbol(capturedPiece),
            ),
          ],
        bp.StandardMove(:final capturedPiece?) when capturedPiece.isNotEmpty =>
          [
            FadeOutAnimation(square: to, piece: _pieceSymbol(capturedPiece)),
          ],
        _ => const [],
      },
    ];
  }

  SlideAnimation? _castlingRookAnimation(
    bp.SquareIndex rookSquare,
    bp.CastlingDirection dir,
    int kingTo,
    List<String> currBoard,
  ) {
    final rookFrom = size.denseIndex(rookSquare);
    final rookTo = dir == .kingside ? kingTo - 1 : kingTo + 1;
    if (rookFrom == rookTo ||
        rookTo < 0 ||
        rookTo >= currBoard.length ||
        currBoard[rookTo].isEmpty) {
      return null;
    }
    return SlideAnimation(from: rookFrom, to: rookTo);
  }

  List<ExplodeAnimation> _explosionAnimations(
    int from,
    int to,
    bp.SquareIndex fromSq,
    List<String> currBoard,
  ) {
    final prevBoard = history[history.length - 2].board;
    return [
      if (currBoard[to].isEmpty)
        if (_pieceSymbol(prevBoard[fromSq]) case final attacker
            when attacker.isNotEmpty)
          ExplodeAnimation(square: to, piece: attacker),
      for (int sq = 0; sq < currBoard.length; sq++)
        if (sq != from && currBoard[sq].isEmpty)
          if (_pieceSymbol(prevBoard[size.fromDenseIndex(sq)]) case final prev
              when prev.isNotEmpty)
            ExplodeAnimation(square: sq, piece: prev),
    ];
  }

  /// Gets the [PlayState] for [player] in this game.
  PlayState playState(Colour? player) {
    if (gameState == .finished) return .finished;
    if (gameState == .idle ||
        player == null ||
        (player != .white && player != .black)) {
      return .observing;
    }
    return turn == player ? .ourTurn : .theirTurn;
  }

  /// Builds a [SquaresState] from the current state of the game, from the
  /// perspective of [player].
  ///
  /// Pass [animations] to override the animations on the resulting [BoardState]
  /// (for example with [PieceAnimation.diff] after an undo), or
  /// [animationBuilder] to transform or extend the default move animations.
  SquaresState squaresState(
    Colour player, {
    List<PieceAnimation>? animations,
    MoveAnimationBuilder? animationBuilder,
  }) {
    return SquaresState(
      player: player,
      state: playState(player),
      variant: variant,
      board: _buildBoardState(
        player,
        animations: animations,
        animationBuilder: animationBuilder,
      ),
      moves: movesForPlayer(player),
      history: history.map((e) => e.move).nonNulls.toList(),
      hands: handSymbols,
      gates: gateSymbols,
      result: result,
    );
  }

  /// Gets all the available moves (in Bishop format) for [player].
  /// If it's [player]'s turn, this will generate legal moves, and if not it
  /// will generate premoves.
  List<Move> movesForPlayer(Colour player, {bool allowPremoves = true}) =>
      turn == player
      ? generateLegalMoves()
      : (allowPremoves ? generatePremoves() : const []);

  /// Resolves a [premove] (generated on the opponent's turn) against the
  /// current position's legal moves, returning the matching legal [Move] or
  /// null if the premove is not legal in the current position.
  Move? resolvePremove(Move premove) =>
      generateLegalMoves().resolvePremove(premove);

  /// Resolves [premove] against the current legal moves and executes it.
  /// Returns false if the premove is not legal in the current position.
  bool makePremove(Move premove) {
    final resolved = resolvePremove(premove);
    if (resolved == null) return false;
    return makeMove(resolved);
  }
}
