import 'package:squares/squares.dart';

extension SquaresBoardSizeExtension on BoardSize {
  /// Horizontal size divided by vertical size.
  double get aspectRatio => h / v;

  /// Gets a dense square index (`0 .. numSquares - 1`) for display [rank],
  /// [file], and [orientation].
  int denseSquare(int rank, int file, Colour orientation) =>
      (orientation == .white ? rank : v - rank - 1) * h +
      (orientation == .white ? file : h - file - 1);

  /// Returns a human-readable name for a dense [square] on a board of this size.
  /// e.g. c1, h6.
  String denseSquareName(int square) => squareName(fromDenseIndex(square));

  /// Converts a human-readable square name into a dense square index
  /// (`0 .. numSquares - 1`), or [Squares.hand] for `'hand'`.
  int denseSquareNumber(String name) {
    if (name.toLowerCase() == 'hand') return Squares.hand;
    return denseIndex(squareNumber(name));
  }

  /// Returns the 1-based rank that a dense [square] is on.
  int denseRank(int square) => v - (square ~/ h);

  /// Returns the 0-based file that a dense [square] is on.
  int denseFile(int square) => square % h;

  /// Calculates the difference in ranks between two dense squares.
  int rankDiff(int from, int to) => denseRank(to) - denseRank(from);

  /// Calculates the difference in files between two dense squares.
  int fileDiff(int from, int to) => denseFile(to) - denseFile(from);

  /// Returns true if a dense [square] is a light square.
  bool isLightSquare(int square) =>
      (denseRank(square) + denseFile(square)) % 2 == 0;

  /// Returns true if a dense [square] is a dark square.
  bool isDarkSquare(int square) => !isLightSquare(square);

  /// Returns true if a dense [square] is on the board.
  bool isDenseOnBoard(int square) => square >= 0 && square < numSquares;
}
