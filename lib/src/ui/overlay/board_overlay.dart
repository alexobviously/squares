import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

part 'piece_overlay.dart';

/// Builds a map of arbitrary [children] in a board arrangement, according to
/// [size] and [orientation]. The keys of [children] should be square indices.
class const BoardOverlay({
  super.key,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Determines which way around the board is facing.
  /// [Colour.white] will place the white pieces at the bottom,
  /// and [Colour.black] will place the black pieces there.
  /// You likely want to take this from `BoardState.orientation`.
  final Colour orientation = .white,

  /// Child widgets to draw on the board, at the indices specified by their keys.
  required final Map<int, Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BoardBuilder(size: size, builder: _child);
  }

  Widget _child(int rank, int file, double squareSize) {
    int square = size.denseSquare(rank, file, orientation);
    Widget child =
        children[square] ??
        SizedBox(
          width: squareSize,
          height: squareSize,
        );
    return child;
  }
}
