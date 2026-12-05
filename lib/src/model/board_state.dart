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
  final Colour turn = .white,

  /// Determines which way around the board is facing.
  /// [Colour.white] will place the white pieces at the bottom,
  /// and [Colour.black] will place the black pieces there.
  Colour? orientation,

  /// The square that the last move started on.
  final int? lastFrom,

  /// The square that the last move finished on.
  final int? lastTo,

  /// If a king is in check, which square is it on?
  final int? checkSquare,

  /// Explicit piece animations to play when transitioning into this state
  /// (e.g. castling king + rook, en passant fade-out, Crazyhouse drop, Atomic
  /// explosions, or custom [PieceAnimation] subclasses).
  ///
  /// When empty, [BoardPieces] falls back to sliding [lastFrom] to [lastTo].
  final List<PieceAnimation> animations = const [],
}) {
  /// Determines which way around the board is facing.
  /// [Colour.white] will place the white pieces at the bottom,
  /// and [Colour.black] will place the black pieces there.
  final Colour orientation = orientation ?? turn;

  /// The player whose turn it isn't.
  Colour get waitingPlayer => turn.opponent;

  factory empty() => const BoardState(board: []);

  BoardState copyWith({
    List<String>? board,
    Colour? turn,
    Colour? orientation,
    int? lastFrom,
    int? lastTo,
    int? checkSquare,
    List<PieceAnimation>? animations,
    bool clearLastMove = false,
    bool clearCheck = false,
    bool clearAnimations = false,
  }) {
    return BoardState(
      board: board ?? this.board,
      turn: turn ?? this.turn,
      orientation: orientation ?? this.orientation,
      lastFrom: clearLastMove ? null : (lastFrom ?? this.lastFrom),
      lastTo: clearLastMove ? null : (lastTo ?? this.lastTo),
      checkSquare: clearCheck ? null : (checkSquare ?? this.checkSquare),
      animations: clearAnimations ? const [] : (animations ?? this.animations),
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
  BoardState flipped() => copyWith(orientation: orientation.opponent);

  /// Returns a copy of this state with diff-based [animations] computed from
  /// [previous] to this board — useful for undos and arbitrary position jumps.
  BoardState animatedFrom(
    BoardState previous, {
    BoardSize size = .standard,
    SlideAnimationFactory? onSlide,
    SquareAnimationFactory? onAppear,
    SquareAnimationFactory? onRemove,
  }) => copyWith(
    animations: PieceAnimation.diff(
      previous.board,
      board,
      size: size,
      onSlide: onSlide,
      onAppear: onAppear,
      onRemove: onRemove,
    ),
  );

  Colour playerForState(PlayState playState) =>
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
          listEquals(board, other.board) &&
          listEquals(animations, other.animations);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(board),
    turn,
    orientation,
    lastFrom,
    lastTo,
    checkSquare,
    Object.hashAll(animations),
  );
}
