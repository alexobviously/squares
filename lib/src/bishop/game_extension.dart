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
      size: size,
      board: boardState(player),
      moves: squaresMoves(player),
      history: squaresHistory,
      hands: handSymbols,
      gates: gateSymbols,
      result: result,
    );
  }

  /// Gets all the available moves (in Bishop format) for [player].
  /// If it's [player]'s turn, this will generate legal moves, and if not it
  /// will generate premoves.
  List<bp.Move> movesForPlayer(Colour player, {bool allowPremoves = true}) =>
      turn == player
      ? generateLegalMoves()
      : (allowPremoves ? generatePremoves() : const []);

  /// Gets all the available moves (in [BoardMove] format) for [player].
  /// If it's [player]'s turn, this will generate legal moves, and if not it
  /// will generate premoves.
  List<BoardMove> squaresMoves(Colour player, {bool allowPremoves = true}) {
    final bool isLegalForCurrentState = turn == player;
    return movesForPlayer(
      player,
      allowPremoves: allowPremoves,
    ).map(
      (m) => squaresMove(
        m,
        stateHash: isLegalForCurrentState ? state.hash : null,
      ),
    ).toList();
  }

  /// Returns the move history in [BoardMove] format.
  List<BoardMove> get squaresHistory => history
      .where((e) => e.move != null)
      .map((e) => squaresMove(e.move!))
      .toList();

  /// Converts a Bishop [move] to a [BoardMove] in O(1).
  BoardMove squaresMove(bp.Move move, {int? stateHash}) =>
      .fromBishop(move, variant, stateHash: stateHash);

  /// Converts a [BoardMove] to a Bishop [bp.Move].
  /// Uses [BoardMove.bishopMove] directly in O(1) when it was generated as a
  /// legal move for the current [state.hash]; otherwise resolves against the
  /// current legal moves via algebraic lookup. Returns null if not valid.
  bp.Move? bishopMove(BoardMove move) {
    if (move.bishopMove != null && move.stateHash == state.hash) {
      return move.bishopMove;
    }
    String alg = size.moveToAlgebraic(move);
    return getMove(alg);
  }

  /// Converts a [BoardMove] to Bishop format and makes it.
  /// Returns false if the move is invalid.
  bool makeSquaresMove(BoardMove move) {
    bp.Move? m = bishopMove(move);
    if (m == null) return false;
    return makeMove(m);
  }
}
