part of 'board.dart';

/// A function to build a widget from [rank], [file] and [squareSize].
typedef SquareBuilder = Widget? Function(int rank, int file, double squareSize);

/// A function to build a widget from [index] and [squareSize].
typedef IndexSquareBuilder = Widget? Function(int index, double squareSize);

/// Builds a grid of widgets of [size], according to [builder].
class const BoardBuilder({
  super.key,

  /// A function to build a widget from [rank], [file] and [squareSize].
  required final SquareBuilder builder,

  /// The size of the board.
  final BoardSize size = .standard,

  /// If false, elements will not necessarily be aligned to their squares.
  final bool forceSquareAlignment = true,
}) extends StatelessWidget {
  /// Alternative way to build a `BoardBuilder`, using an [index] instead of
  /// [rank] and [file].
  factory index({
    Key? key,
    required IndexSquareBuilder builder,
    BoardSize size = .standard,
    bool forceSquareAlignment = true,
    Colour orientation = .white,
  }) =>
      BoardBuilder(
        key: key,
        builder: (rank, file, squareSize) =>
            builder(size.denseSquare(rank, file, orientation), squareSize),
        size: size,
        forceSquareAlignment: forceSquareAlignment,
      );

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: size.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          double squareSize = constraints.maxWidth / size.h;
          return Column(
            children: List.generate(
              size.v,
              (rank) => Row(
                children: List.generate(
                  size.h,
                  (file) => forceSquareAlignment
                      ? SizedBox(
                          width: squareSize,
                          height: squareSize,
                          child: builder(rank, file, squareSize),
                        )
                      : builder(rank, file, squareSize) ?? Container(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
