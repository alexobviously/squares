import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

class const PieceWidget({
  super.key,

  /// A widget that represents the piece.
  required final Widget child,

  /// A single-character symbol representing the piece of the square. e.g. 'N', 'k'.
  required final PartialMove move,

  /// Whether the piece on this square can be dragged.
  final bool draggable = true,

  /// Whether the piece can be interacted with.
  /// This must be false when any other piece is being dragged, to avoid
  /// the GestureDetector absorbing the drag.
  final bool interactible = true,

  /// The size of the piece being dragged will be multiplied by this.
  /// 1.5 is a good value for mobile, but 1.0 is preferable for web.
  final double dragFeedbackSize = 2.0,

  /// A vector to offset the position of dragged pieces by, relative to the size of the piece.
  /// No offset is recommended for web, and Offset(0,-1) for mobile, in which case
  /// the bottom of the piece will be anchored to the finger.
  final Offset dragFeedbackOffset = const Offset(0.0, -1.0),

  /// Called when the piece is tapped.
  final VoidCallback? onTap,

  /// Called when a drag is started.
  final VoidCallback? onDragStarted,

  /// Called when a drag is cancelled.
  final VoidCallback? onDragCancelled,

  /// Called when a drag ends, i.e. it was dropped on a target.
  final void Function(DraggableDetails)? onDragEnd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!interactible) return IgnorePointer(child: child);
    Widget piece = GestureDetector(
      onTap: onTap,
      child: child,
    );
    if (!draggable) return piece;

    return LayoutBuilder(
      builder: (context, constraints) {
        double size = 50;
        if (constraints.maxWidth != double.infinity) {
          size = constraints.maxWidth;
        } else if (constraints.maxHeight != double.infinity) {
          size = constraints.maxHeight;
        }
        double fbSize = size * dragFeedbackSize;

        return Draggable<PartialMove>(
          data: move,
          hitTestBehavior: .translucent,
          feedback: Transform.translate(
            offset: Offset(
              ((dragFeedbackOffset.dx - 1) * fbSize) / 2,
              ((dragFeedbackOffset.dy - 1) * fbSize) / 2,
            ),
            child: SizedBox(
              width: fbSize,
              height: fbSize,
              child: piece,
            ),
          ),
          dragAnchorStrategy: pointerDragAnchorStrategy,
          childWhenDragging: Opacity(
            opacity: 0.5,
            child: piece,
          ),
          onDragStarted: onDragStarted,
          onDraggableCanceled: (_, _) => onDragCancelled?.call(),
          onDragEnd: onDragEnd,
          maxSimultaneousDrags: 1,
          child: FittedBox(child: piece),
        );
      },
    );
  }
}
