import 'package:flutter/gestures.dart';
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

  /// Minimum pointer travel (in logical pixels) before a drag begins.
  /// Prevents quick taps from flashing the drag feedback while still feeling
  /// much snappier than Flutter's default 18px touch slop. Set to 0 for
  /// immediate pickup on pointer down.
  final double dragStartDistance = 4.0,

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
    Widget piece = onTap != null
        ? GestureDetector(
            onTap: onTap,
            child: child,
          )
        : child;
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

        return _DistanceDraggable<PartialMove>(
          distance: dragStartDistance,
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

class _DistanceDraggable<T extends Object> extends Draggable<T> {
  const _DistanceDraggable({
    required this.distance,
    required super.child,
    required super.feedback,
    super.data,
    super.childWhenDragging,
    super.dragAnchorStrategy,
    super.maxSimultaneousDrags,
    super.onDragStarted,
    super.onDraggableCanceled,
    super.onDragEnd,
    super.hitTestBehavior,
  });

  final double distance;

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) {
    return _DistanceMultiDragGestureRecognizer(
      distance: distance,
      allowedButtonsFilter: allowedButtonsFilter,
    )..onStart = onStart;
  }
}

class _DistanceMultiDragGestureRecognizer extends MultiDragGestureRecognizer {
  _DistanceMultiDragGestureRecognizer({
    required this.distance,
    super.allowedButtonsFilter,
  }) : super(debugOwner: null);

  final double distance;

  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) =>
      _DistancePointerState(
        event.position,
        event.kind,
        gestureSettings,
        distance,
      );

  @override
  String get debugDescription => 'distance multidrag';
}

class _DistancePointerState extends MultiDragPointerState {
  _DistancePointerState(
    super.initialPosition,
    super.kind,
    super.gestureSettings,
    this.distance,
  );

  final double distance;
  GestureMultiDragStartCallback? _starter;
  bool _started = false;

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    if (_started) return;
    if (distance <= 0 ||
        (pendingDelta != null && pendingDelta!.distance >= distance)) {
      _started = true;
      starter(initialPosition);
    } else {
      _starter = starter;
    }
  }

  @override
  void checkForResolutionAfterMove() {
    if (_started || pendingDelta == null) return;
    if (pendingDelta!.distance >= distance) {
      if (_starter != null) {
        final starter = _starter!;
        _starter = null;
        _started = true;
        starter(initialPosition);
      } else {
        resolve(GestureDisposition.accepted);
      }
    }
  }

  @override
  void dispose() {
    _starter = null;
    super.dispose();
  }
}
