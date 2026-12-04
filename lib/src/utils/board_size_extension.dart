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

  static final RegExp _moveRegex =
      RegExp(r'([a-z][0-9]+)([a-z][0-9]+)([a-z])?');

  /// Creates a [BoardMove] from an algebraic string (e.g. `a2a3`, `g6f3`,
  /// `e7e8q`, `e@g7`, `g7f6/e`, `pass`) for a board of this size.
  BoardMove moveFromAlgebraic(String alg) {
    if (alg == 'pass') {
      return const BoardMove(
        from: Squares.invalid,
        to: Squares.invalid,
        pass: true,
      );
    }
    if (alg.length > 1 && alg[1] == '@') {
      return BoardMove(
        from: Squares.hand,
        to: denseSquareNumber(alg.substring(2)),
        piece: alg[0],
      );
    }
    List<String> sections = alg.split('/');
    String move = sections.first;
    final m = _moveRegex.firstMatch(move);
    if (m == null) {
      throw Exception('Invalid move string: $alg');
    }
    int from = denseSquareNumber(m.group(1)!);
    int to = denseSquareNumber(m.group(2)!);
    String? promo = m.group(3);
    String? piece;
    int? gatingSquare;
    if (sections.length > 1) {
      String gate = sections.last;
      piece = gate[0];
      gatingSquare =
          gate.length > 2 ? denseSquareNumber(gate.substring(1)) : from;
    }

    return BoardMove(
      from: from,
      to: to,
      promo: promo,
      piece: piece,
      gatingSquare: gatingSquare,
    );
  }

  /// Returns an algebraic string (e.g. `a2a3`, `g6f3`) for a given [move].
  String moveToAlgebraic(BoardMove move) {
    if (move.pass) return 'pass';
    if (move.handDrop) {
      return '${move.piece!.toLowerCase()}@${denseSquareName(move.to)}';
    }
    String from = denseSquareName(move.from);
    String to = denseSquareName(move.to);
    String alg = '$from$to';
    if (move.promotion) alg = '$alg${move.promo!.toLowerCase()}';
    if (move.gate) {
      alg = '$alg/${move.piece!.toLowerCase()}';
      if (move.gatingSquare != null) {
        alg = '$alg${denseSquareName(move.gatingSquare!)}';
      }
    }
    return alg;
  }
}
