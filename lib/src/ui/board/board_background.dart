part of 'board.dart';

/// The background layer of a board. Contains coloured boxes, potentially with markers.
class const BoardBackground({
  super.key,

  /// Configuration for the background. Determines which squares to draw, and
  /// allows an opacity for squares to be defined.
  final BackgroundConfig config = .standard,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Determines which way around the board is facing.
  /// [Colour.white] will place the white pieces at the bottom,
  /// and [Colour.black] will place the black pieces there.
  final Colour orientation = .white,

  /// Colour scheme for the board.
  final BoardTheme theme = .blueGrey,

  /// Squares that should be highlighted (i.e. have their background colour set).
  /// The key is the square index.
  final Map<int, HighlightType> highlights = const {},

  /// Squares that should be marked. The key is the square index.
  final Map<int, Marker> markers = const {},

  /// Widget builders for the various types of square highlights used.
  final MarkerTheme markerTheme = .basic,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BoardBuilder(
      size: size,
      builder: (rank, file, squareSize) =>
          _square(context, rank, file, squareSize),
    );
  }

  Widget _square(BuildContext context, int rank, int file, double squareSize) {
    int id = size.denseSquare(rank, file, orientation);

    Color squareColour = config.drawNormalSquares
        ? (((rank + file) % 2 == 0) ? theme.lightSquare : theme.darkSquare)
        : const Color(0x00000000);
    if (config.drawHighlightedSquares && highlights.containsKey(id)) {
      squareColour = Color.alphaBlend(
        theme.highlight(highlights[id]!),
        squareColour,
      );
    }
    if (config.opacity != null &&
        (squareColour.a >= 1.0 || config.modifyTranslucentOpacity)) {
      squareColour = squareColour.withValues(
        alpha: squareColour.a * config.opacity!,
      );
    }

    Widget? marker;
    if (config.drawMarkers && markers.containsKey(id)) {
      final m = markers[id]!;
      marker = m.hasPiece
          ? markerTheme.piece(context, squareSize, theme.highlight(m.colour))
          : markerTheme.empty(context, squareSize, theme.highlight(m.colour));
    }

    return AnimatedDecorationContainer(
      duration: const Duration(milliseconds: 100),
      decoration: config.squareDecoration.copyWith(color: squareColour),
      width: squareSize,
      height: squareSize,
      child: marker,
    );
  }
}
