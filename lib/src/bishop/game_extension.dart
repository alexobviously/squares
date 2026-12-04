import 'package:bishop/bishop.dart' as bp;
import 'package:squares/squares.dart';

extension SquaresGameExtensions on bp.Game {
  /// Gets the current [SquaresGameState].
  SquaresGameState get gameState => gameOver ? .finished : .playing;

  /// Builds a [BoardState] from the current state of the game in O(1),
  /// using [BoardSize.denseIndex] without algebraic string round-tripping.
  BoardState boardState([Colour? orientation]) {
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

    return BoardState(
      board: boardSymbols(),
      lastFrom: lastFrom,
      lastTo: lastTo,
      checkSquare: checkSquare,
      turn: turn,
      orientation: orientation,
    );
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
  SquaresState squaresState(Colour player) {
    return SquaresState(
      player: player,
      state: playState(player),
      variant: variant,
      board: boardState(player),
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
