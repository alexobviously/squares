import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// A popup widget used to select pieces to be used for promotion, or for gating.
class const PieceSelector({
  super.key,

  /// Data object holding the configuration for the selector.
  required final PieceSelectorData data,

  /// The theme to use for the 'squares' behind the pieces.
  required final BoardTheme theme,

  /// Widget builders for the various types of square markers used.
  final MarkerTheme markerTheme = .basic,

  /// The set of widgets to use for the pieces.
  required final PieceSet pieceSet,

  /// The size (width/height) of one square.
  required final double squareSize,

  /// Called when a piece is tapped.
  final Function(int)? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    List<Widget> pieces = data.pieces
        .map((p) => p == null ? Container() : pieceSet.piece(context, p))
        .toList();
    return SizedBox(
      width: squareSize,
      height: squareSize * pieces.length,
      child: Column(
        children: [
          ...pieces.asMap().entries.map(
                (e) => GestureDetector(
                  onTap: () => onTap?.call(e.key),
                  child: Container(
                    width: squareSize,
                    height: squareSize,
                    color: e.key % 2 == (data.startLight ? 0 : 1)
                        ? theme.lightSquare
                        : theme.darkSquare,
                    child: Stack(
                      children: [
                        markerTheme.piece(context, squareSize, theme.selected),
                        SizedBox(
                          width: squareSize,
                          height: squareSize,
                          child: FittedBox(child: e.value),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// A piece selector, positioned relative to a board presumably behind it.
class const PositionedPieceSelector({
  super.key,

  /// Data object holding the configuration for the selector.
  required final PieceSelectorData data,

  /// The current state of the board behind this piece selector.
  required final BoardState boardState,

  /// The size of the board behind this piece selector.
  required final BoardSize boardSize,

  /// The theme to use for the 'squares' behind the pieces.
  required final BoardTheme theme,

  /// Widget builders for the various types of square markers used.
  final MarkerTheme markerTheme = .basic,

  /// The set of widgets to use for the pieces.
  required final PieceSet pieceSet,

  /// The size (width/height) of one square.
  required final double squareSize,

  /// Called when a piece is tapped.
  final Function(int)? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    int square = data.gate ? (data.gatingSquare ?? data.square) : data.square;
    int rank = boardSize.squareRank(square) - 1;
    int file = boardSize.squareFile(square);
    bool flip = (data.gate && boardState.orientation == boardState.turn) ||
        ((boardState.orientation == Squares.white && rank == 0) ||
            (boardState.orientation == Squares.black &&
                rank == boardSize.maxRank));
    if (boardState.orientation == Squares.white) {
      rank = boardSize.v - rank - 1;
    }
    if (boardState.orientation == Squares.black) {
      file = boardSize.h - file - 1;
    }
    if (flip) {
      rank = rank - data.pieces.length + 1;
    }
    double x = squareSize * file;
    double y = squareSize * rank;
    return Positioned(
      left: x,
      top: y,
      child: PieceSelector(
        data: data,
        theme: theme,
        markerTheme: markerTheme,
        pieceSet: pieceSet,
        squareSize: squareSize,
        onTap: onTap,
      ),
    );
  }
}
