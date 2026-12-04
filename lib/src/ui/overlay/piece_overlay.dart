part of 'board_overlay.dart';

/// Builds a map of [pieces] in a board arrangement, according to [size] and
/// [orientation], using [pieceSet] to determine the piece widgets.
class const PieceOverlay({
  super.key,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Determines which way around the board is facing.
  /// [Colour.white] will place the white pieces at the bottom,
  /// and [Colour.black] will place the black pieces there.
  /// You likely want to take this from `BoardState.orientation`.
  final Colour orientation = .white,

  /// Pieces to draw on the board, at the indices specified by their keys.
  required final Map<int, String> pieces,

  /// The set of widgets to use for pieces.
  required final PieceSet pieceSet,

  /// Opacity of the pieces.
  final double opacity = Squares.defaultPremovePieceOpacity,
}) extends StatelessWidget {
  /// Creates a `PieceOverlay` with a single [piece], drawn at [square].
  factory single({
    Key? key,
    BoardSize size = .standard,
    Colour orientation = .white,
    required PieceSet pieceSet,
    double opacity = Squares.defaultPremovePieceOpacity,
    required int square,
    required String piece,
  }) =>
      PieceOverlay(
        key: key,
        size: size,
        orientation: orientation,
        pieces: {square: piece},
        pieceSet: pieceSet,
        opacity: opacity,
      );

  @override
  Widget build(BuildContext context) {
    return BoardOverlay(
      size: size,
      orientation: orientation,
      children:
          pieces.map((sq, symbol) => MapEntry(sq, _piece(context, symbol))),
    );
  }

  Widget _piece(BuildContext context, String symbol) {
    return Opacity(
      opacity: opacity,
      child: pieceSet.piece(context, symbol),
    );
  }
}
