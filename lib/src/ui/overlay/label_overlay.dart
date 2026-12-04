import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// An overlay that builds rank and file labels.
class const LabelOverlay({
  super.key,

  /// Defines how and where labels are built.
  final LabelConfig config = .standard,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Determines which way around the board is facing.
  /// [Colour.white] will place the white pieces at the bottom,
  /// and [Colour.black] will place the black pieces there.
  final Colour orientation = .white,

  /// Colour scheme for the board.
  required final BoardTheme theme,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BoardBuilder(size: size, builder: _square);
  }

  Widget _square(int rank, int file, double squareSize) {
    Color textColour =
        ((rank + file) % 2 == 1) ? theme.lightSquare : theme.darkSquare;
    Widget? label;
    int targetRank = config.fileLabelPosition == .top ? 0 : size.maxRank;
    int targetFile = config.rankLabelPosition == .left ? 0 : size.maxFile;
    bool labelFile = rank == targetRank;
    bool labelRank = file == targetFile;
    bool labels = labelFile || labelRank;
    final (fileAlignment, rankAlignment) =
        _alignments(config.fileLabelPosition, config.rankLabelPosition);
    bool flipped = orientation == .black;
    double labelSize = squareSize * config.labelScale;
    TextStyle ts = config.textStyle.copyWith(color: textColour);

    if (labels) {
      label = Stack(
        children: [
          if (labelFile)
            Align(
              alignment: fileAlignment,
              child: Padding(
                padding: const .all(1.0),
                child: SizedBox(
                  height: labelSize,
                  child: FittedBox(
                    fit: .fitHeight,
                    child: Text(
                      config.fileLabeller(flipped ? size.h - file - 1 : file),
                      style: ts,
                    ),
                  ),
                ),
              ),
            ),
          if (labelRank)
            Align(
              alignment: rankAlignment,
              child: Padding(
                padding: const .all(1.0),
                child: SizedBox(
                  height: labelSize,
                  child: FittedBox(
                    fit: .fitHeight,
                    child: Text(
                      config.rankLabeller(flipped ? rank : size.v - rank - 1),
                      style: ts,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    return SizedBox(
      width: squareSize,
      height: squareSize,
      child: label,
    );
  }

  (Alignment, Alignment) _alignments(
    FileLabelPosition f,
    RankLabelPosition r,
  ) =>
      switch ((f, r)) {
        (.bottom, .right) => (.bottomLeft, .topRight),
        (.bottom, .left) => (.bottomRight, .topLeft),
        (.top, .right) => (.topLeft, .bottomRight),
        (.top, .left) => (.topRight, .bottomLeft),
      };
}
