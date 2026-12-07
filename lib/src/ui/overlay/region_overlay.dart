import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// Builder for custom per-square widgets inside a [RegionOverlay].
typedef RegionSquareBuilder = Widget? Function(
  BuildContext context,
  int square,
  double squareSize,
);

/// Renders a Bishop [Region] (such as a King of the Hill centre, Legan or
/// Troitzky promotion zone, or Xiangqi palace) as a board underlay or overlay.
///
/// Supports both a fast single-[CustomPaint] mode ([fillColor] and outer
/// perimeter [borderColor]) and a custom [squareBuilder] that mounts widgets
/// only for squares inside [region].
class const RegionOverlay({
  super.key,

  /// The Bishop [Region] (e.g. from `variant.regions['hill']` or a custom
  /// [BoardRegion]) to display.
  required final Region region,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Current board orientation.
  final Colour orientation = .white,

  /// Optional fill tint painted on every square inside [region].
  final Color? fillColor,

  /// Optional outline colour painted along the outer perimeter edges of
  /// [region] (edges whose neighbour is outside [region]).
  final Color? borderColor,

  /// Stroke width for [borderColor].
  final double borderWidth = 2.0,

  /// Optional custom widget builder invoked only for squares inside [region].
  final RegionSquareBuilder? squareBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final denseSquares = <int>{
      for (final sq in region.squares(size))
        if (size.onBoard(sq)) size.denseIndex(sq),
    };
    if (denseSquares.isEmpty) return const SizedBox.shrink();

    return IgnorePointer(
      child: BoardLayoutBuilder(
        size: size,
        builder: (context, squareSize) {
          final boardWidth = squareSize * size.h;
          final boardHeight = squareSize * size.v;

          final paintLayer = (fillColor != null || borderColor != null)
              ? CustomPaint(
                  size: Size(boardWidth, boardHeight),
                  painter: _RegionPainter(
                    squares: denseSquares,
                    size: size,
                    orientation: orientation,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    borderWidth: borderWidth,
                  ),
                )
              : null;

          if (squareBuilder == null) {
            return SizedBox(
              width: boardWidth,
              height: boardHeight,
              child: paintLayer,
            );
          }

          return SizedBox(
            width: boardWidth,
            height: boardHeight,
            child: Stack(
              children: [
                ?paintLayer,
                for (final sq in denseSquares)
                  if (squareBuilder!(context, sq, squareSize) case final w?)
                    _positionSquare(sq, squareSize, w),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _positionSquare(int sq, double squareSize, Widget child) {
    int rank = sq ~/ size.h;
    int file = sq % size.h;
    if (orientation == .black) {
      rank = size.v - rank - 1;
      file = size.h - file - 1;
    }
    return Positioned(
      left: file * squareSize,
      top: rank * squareSize,
      width: squareSize,
      height: squareSize,
      child: child,
    );
  }
}

class _RegionPainter({
  required final Set<int> squares,
  required final BoardSize size,
  required final Colour orientation,
  required final Color? fillColor,
  required final Color? borderColor,
  required final double borderWidth,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size canvasSize) {
    final sqW = canvasSize.width / size.h;
    final sqH = canvasSize.height / size.v;

    if (fillColor != null) {
      final fillPaint = Paint()..color = fillColor!;
      for (final sq in squares) {
        final (col, row) = _displayCoords(sq);
        canvas.drawRect(
          Rect.fromLTWH(col * sqW, row * sqH, sqW, sqH),
          fillPaint,
        );
      }
    }

    if (borderColor != null && borderWidth > 0) {
      final borderPaint = Paint()
        ..color = borderColor!
        ..strokeWidth = borderWidth
        ..style = .stroke
        ..strokeCap = .square;

      final inset = borderWidth / 2;
      for (final sq in squares) {
        final (col, row) = _displayCoords(sq);
        final left = col * sqW;
        final top = row * sqH;
        final right = left + sqW;
        final bottom = top + sqH;

        final rank = sq ~/ size.h;
        final file = sq % size.h;
        final flipped = orientation == .black;

        bool hasNeighbour(int dr, int df) {
          final nr = rank + dr;
          final nf = file + df;
          if (nr < 0 || nr >= size.v || nf < 0 || nf >= size.h) return false;
          return squares.contains(nr * size.h + nf);
        }

        // Top edge in display space corresponds to rank - 1 (white) or rank + 1 (black).
        if (!hasNeighbour(flipped ? 1 : -1, 0)) {
          canvas.drawLine(
            Offset(left + inset, top + inset),
            Offset(right - inset, top + inset),
            borderPaint,
          );
        }
        if (!hasNeighbour(flipped ? -1 : 1, 0)) {
          canvas.drawLine(
            Offset(left + inset, bottom - inset),
            Offset(right - inset, bottom - inset),
            borderPaint,
          );
        }
        if (!hasNeighbour(0, flipped ? 1 : -1)) {
          canvas.drawLine(
            Offset(left + inset, top + inset),
            Offset(left + inset, bottom - inset),
            borderPaint,
          );
        }
        if (!hasNeighbour(0, flipped ? -1 : 1)) {
          canvas.drawLine(
            Offset(right - inset, top + inset),
            Offset(right - inset, bottom - inset),
            borderPaint,
          );
        }
      }
    }
  }

  (int, int) _displayCoords(int sq) {
    int rank = sq ~/ size.h;
    int file = sq % size.h;
    if (orientation == .black) {
      rank = size.v - rank - 1;
      file = size.h - file - 1;
    }
    return (file, rank);
  }

  @override
  bool shouldRepaint(covariant _RegionPainter oldDelegate) =>
      size != oldDelegate.size ||
      orientation != oldDelegate.orientation ||
      fillColor != oldDelegate.fillColor ||
      borderColor != oldDelegate.borderColor ||
      borderWidth != oldDelegate.borderWidth ||
      squares.length != oldDelegate.squares.length ||
      !squares.containsAll(oldDelegate.squares);
}
