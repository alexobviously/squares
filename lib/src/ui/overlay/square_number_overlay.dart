import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// An overlay that displays the square numbers. Primarily for debugging.
class const SquareNumberOverlay({
  super.key,

  /// The orientation that the board is being viewed from.
  /// Required because this is a debugging tool and I want to help you :)
  required final Colour orientation,
  final BoardSize size = .standard,

  /// Style of the number text.
  final TextStyle? textStyle,

  /// Whether to show the background circle.
  final bool showCircle = true,

  /// Colour of the background circle.
  final Color? circleColour,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BoardBuilder.index(
      orientation: orientation,
      size: size,
      builder: (i, size) => Padding(
        padding: .all(size / 4),
        child: Container(
          decoration: showCircle
              ? BoxDecoration(
                  color: circleColour ?? const Color(0xffffffff),
                  borderRadius: .circular(size / 2),
                )
              : null,
          child: FittedBox(
            child: Center(child: Text('$i', style: textStyle)),
          ),
        ),
      ),
    );
  }
}
