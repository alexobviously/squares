part of 'board.dart';

/// The background layer of a board. Paints coloured squares and smoothly
/// cross-faded highlights in a single [CustomPaint], with any active move
/// markers positioned on top.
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

  /// Duration of highlight colour cross-fade animations.
  /// Set to [Duration.zero] for instant highlights.
  final Duration highlightDuration = const Duration(milliseconds: 100),

  /// Dense square indices that are blocked/holes (`*`) and should be omitted
  /// (or filled with [BackgroundConfig.blockedSquareColor]).
  final Set<int> blockedSquares = const {},
}) extends StatefulWidget {
  @override
  State<BoardBackground> createState() => _BoardBackgroundState();
}

class _BoardBackgroundState extends State<BoardBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: widget.highlightDuration,
    vsync: this,
    value: 1.0,
  );
  late Map<int, HighlightType> _previousHighlights = widget.highlights;

  @override
  void didUpdateWidget(covariant BoardBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlightDuration != oldWidget.highlightDuration) {
      _controller.duration = widget.highlightDuration;
    }

    if (!mapEquals(oldWidget.highlights, widget.highlights)) {
      _previousHighlights = oldWidget.highlights;
      if (widget.highlightDuration == .zero) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BoardLayoutBuilder(
      size: widget.size,
      builder: (context, squareSize) {
        final boardWidth = squareSize * widget.size.h;
        final boardHeight = squareSize * widget.size.v;
        final paintLayer = RepaintBoundary(
          child: CustomPaint(
            size: Size(boardWidth, boardHeight),
            painter: _BoardBackgroundPainter(
              config: widget.config,
              size: widget.size,
              orientation: widget.orientation,
              theme: widget.theme,
              previousHighlights: _previousHighlights,
              highlights: widget.highlights,
              blockedSquares: widget.blockedSquares,
              animation: _controller,
            ),
          ),
        );

        if (!widget.config.drawMarkers || widget.markers.isEmpty) {
          return paintLayer;
        }

        return SizedBox(
          width: boardWidth,
          height: boardHeight,
          child: Stack(
            children: [
              paintLayer,
              for (final entry in widget.markers.entries)
                if (widget.size.isDenseOnBoard(entry.key))
                  _positionedMarker(
                    context,
                    entry.key,
                    entry.value,
                    squareSize,
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _positionedMarker(
    BuildContext context,
    int id,
    Marker marker,
    double squareSize,
  ) {
    int rank = id ~/ widget.size.h;
    int file = id % widget.size.h;
    if (widget.orientation == .black) {
      rank = widget.size.v - rank - 1;
      file = widget.size.h - file - 1;
    }
    final colour = widget.theme.highlight(marker.colour);
    return Positioned(
      left: file * squareSize,
      top: rank * squareSize,
      width: squareSize,
      height: squareSize,
      child: marker.hasPiece
          ? widget.markerTheme.piece(context, squareSize, colour)
          : widget.markerTheme.empty(context, squareSize, colour),
    );
  }
}

class _BoardBackgroundPainter({
  required final BackgroundConfig config,
  required final BoardSize size,
  required final Colour orientation,
  required final BoardTheme theme,
  required final Map<int, HighlightType> previousHighlights,
  required final Map<int, HighlightType> highlights,
  required final Set<int> blockedSquares,
  required final Animation<double> animation,
}) extends CustomPainter {
  this : super(repaint: animation);

  Color _squareColour(int rank, int file, HighlightType? highlight) {
    Color colour = config.drawNormalSquares
        ? (((rank + file) % 2 == 0) ? theme.lightSquare : theme.darkSquare)
        : const Color(0x00000000);

    if (config.drawHighlightedSquares && highlight != null) {
      colour = Color.alphaBlend(theme.highlight(highlight), colour);
    }

    if (config.opacity != null &&
        (colour.a >= 1.0 || config.modifyTranslucentOpacity)) {
      colour = colour.withValues(alpha: colour.a * config.opacity!);
    }
    return colour;
  }

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final squareSize = canvasSize.width / size.h;
    final paint = Paint()..style = .fill;
    final decoration = config.squareDecoration;
    final borderRadius = decoration.borderRadius?.resolve(.ltr);
    final t = animation.value;

    for (int rank = 0; rank < size.v; rank++) {
      for (int file = 0; file < size.h; file++) {
        final id = size.denseSquare(rank, file, orientation);
        if (blockedSquares.contains(id)) {
          if (config.blockedSquareColor case final holeColor?
              when holeColor.a > 0.0) {
            paint.color = holeColor;
            canvas.drawRect(
              Rect.fromLTWH(
                file * squareSize,
                rank * squareSize,
                squareSize,
                squareSize,
              ),
              paint,
            );
          }
          continue;
        }
        final nextHighlight = highlights[id];
        final prevHighlight = previousHighlights[id];
        final nextColour = _squareColour(rank, file, nextHighlight);
        final Color squareColour = (t < 1.0 && prevHighlight != nextHighlight)
            ? Color.lerp(
                _squareColour(rank, file, prevHighlight),
                nextColour,
                t,
              )!
            : nextColour;

        if (squareColour.a == 0.0 && decoration.border == null) continue;

        final rect = Rect.fromLTWH(
          file * squareSize,
          rank * squareSize,
          squareSize,
          squareSize,
        );

        if (squareColour.a > 0.0) {
          paint.color = squareColour;
          if (decoration.shape == .circle) {
            canvas.drawOval(rect, paint);
          } else if (borderRadius != null) {
            canvas.drawRRect(borderRadius.toRRect(rect), paint);
          } else {
            canvas.drawRect(rect, paint);
          }
        }

        decoration.border?.paint(
          canvas,
          rect,
          shape: decoration.shape,
          borderRadius: borderRadius,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardBackgroundPainter oldDelegate) =>
      config != oldDelegate.config ||
      size != oldDelegate.size ||
      orientation != oldDelegate.orientation ||
      theme != oldDelegate.theme ||
      !mapEquals(highlights, oldDelegate.highlights) ||
      !mapEquals(previousHighlights, oldDelegate.previousHighlights) ||
      !setEquals(blockedSquares, oldDelegate.blockedSquares);
}
