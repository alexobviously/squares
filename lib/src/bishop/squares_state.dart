import 'package:flutter/foundation.dart';
import 'package:squares/squares.dart';

/// A state representation containing the common values needed to drive a
/// [BoardController] from a Bishop game.
class const SquaresState({
  /// The player this state is from the perspective of.
  required final Colour player,

  /// The current state of play. Can be observing, ourTurn, theirTurn or finished.
  required final PlayState state,

  /// A representation of the board dimensions.
  required final BoardSize size,

  /// The state of the pieces on the board.
  required final BoardState board,

  /// A list of possible moves.
  /// These could be premoves depending on how this was generated.
  required final List<BoardMove> moves,

  /// The pieces in each player's hand, such as in variants like Crazyhouse.
  final List<List<String>> hands = const [[], []],

  /// The pieces in each player's gate, such as in variants like Musketeer.
  final List<List<String>> gates = const [[], []],

  /// Is there thinking happening? Set this yourself.
  final bool thinking = false,

  /// A history of moves played.
  final List<BoardMove> history = const [],

  /// The result of the game, if it has ended.
  final GameResult? result,
}) {
  /// Can [player] currently move?
  bool canMove(Colour player) =>
      this.player == player ? state == .ourTurn : state == .theirTurn;

  factory initial(
    Colour player, {
    BoardSize size = .standard,
  }) =>
      SquaresState(
        player: player,
        state: .observing,
        size: size,
        board: .empty(),
        moves: const [],
      );

  /// Creates a copy of the state with the relevant values modified.
  SquaresState copyWith({
    Colour? player,
    PlayState? state,
    BoardSize? size,
    BoardState? board,
    List<BoardMove>? moves,
    List<List<String>>? hands,
    List<List<String>>? gates,
    bool? thinking,
    List<BoardMove>? history,
    GameResult? result,
  }) {
    return SquaresState(
      player: player ?? this.player,
      state: state ?? this.state,
      size: size ?? this.size,
      board: board ?? this.board,
      moves: moves ?? this.moves,
      hands: hands ?? this.hands,
      gates: gates ?? this.gates,
      thinking: thinking ?? this.thinking,
      history: history ?? this.history,
      result: result ?? this.result,
    );
  }

  /// Returns a copy of the state, with [board.orientation] flipped.
  SquaresState flipped() => copyWith(board: board.flipped());

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SquaresState &&
          player == other.player &&
          state == other.state &&
          size == other.size &&
          board == other.board &&
          thinking == other.thinking &&
          result == other.result &&
          listEquals(moves, other.moves) &&
          listEquals(history, other.history) &&
          _nestedListEquals(hands, other.hands) &&
          _nestedListEquals(gates, other.gates);

  @override
  int get hashCode => Object.hash(
        player,
        state,
        size,
        board,
        thinking,
        result,
        Object.hashAll(moves),
        Object.hashAll(history),
        Object.hashAll(hands.map(Object.hashAll)),
        Object.hashAll(gates.map(Object.hashAll)),
      );

  @override
  String toString() =>
      'SquaresState(player: $player, state: $state, size: $size, '
      'moves: ${moves.length}, thinking: $thinking, result: $result)';
}

bool _nestedListEquals<T>(List<List<T>> a, List<List<T>> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (!listEquals(a[i], b[i])) return false;
  }
  return true;
}

enum SquaresGameState {
  idle,
  playing,
  finished,
}
