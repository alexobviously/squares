import 'package:flutter/foundation.dart';
import 'package:squares/squares.dart';

/// A representation of a state of a board.
/// Stores the contents of each square in [board], the [turn] to move,
/// [orientation] of the board, and highlights in [lastFrom], [lastTo] and [checkSquare].
class const BoardState({
  /// A list of the pieces on each square of the board.
  /// An empty string indicates no piece is on the square. Otherwise, it should be
  /// a single character string matching an entry in the `PieceSet` being used.
  /// Upper case is white, lower case is black.
  required final List<String> board,

  /// Whose turn is it to play?
  /// 0 for white, 1 for black.
  final int turn = Squares.white,

  /// Determines which way around the board is facing.
  /// 0 (white) will place the white pieces at the bottom,
  /// and 1 will place the black pieces there.
  int? orientation,

  /// The square that the last move started on.
  final int? lastFrom,

  /// The square that the last move finished on.
  final int? lastTo,

  /// If a king is in check, which square is it on?
  final int? checkSquare,
}) {
  /// Determines which way around the board is facing.
  /// 0 (white) will place the white pieces at the bottom,
  /// and 1 will place the black pieces there.
  final int orientation = orientation ?? turn;

  @Deprecated('Please use [turn] instead')
  int get player => turn;

  /// The player whose turn it isn't.
  int get waitingPlayer => 1 - turn;

  factory empty() => const BoardState(board: []);

  BoardState copyWith({
    List<String>? board,
    int? turn,
    int? orientation,
    int? lastFrom,
    int? lastTo,
    int? checkSquare,
  }) {
    return BoardState(
      board: board ?? this.board,
      turn: turn ?? this.turn,
      orientation: orientation ?? this.orientation,
      lastFrom: lastFrom ?? this.lastFrom,
      lastTo: lastTo ?? this.lastTo,
      checkSquare: checkSquare ?? this.checkSquare,
    );
  }

  BoardState updateSquares(Map<int, String> updates) {
    List<String> newBoard = [...board];
    for (final u in updates.entries) {
      newBoard[u.key] = u.value;
    }
    return copyWith(board: newBoard);
  }

  BoardState clearBoard(BoardSize size) =>
      copyWith(board: List.filled(size.numSquares, ''));

  /// Returns a `BoardState` identical to this one, but with [orientation] flipped.
  BoardState flipped() => copyWith(orientation: 1 - orientation);

  int playerForState(PlayState playState) =>
      playState == .theirTurn ? waitingPlayer : turn;

  /// Returns the fen string - the board part only.
  String fen([BoardSize size = .standard]) {
    return board
        .partition(size.h)
        .map((e) => e.countAndReplace('', (c) => '$c').join(''))
        .join('/');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoardState &&
          turn == other.turn &&
          orientation == other.orientation &&
          lastFrom == other.lastFrom &&
          lastTo == other.lastTo &&
          checkSquare == other.checkSquare &&
          listEquals(board, other.board);

  @override
  int get hashCode => Object.hash(
        Object.hashAll(board),
        turn,
        orientation,
        lastFrom,
        lastTo,
        checkSquare,
      );
}
