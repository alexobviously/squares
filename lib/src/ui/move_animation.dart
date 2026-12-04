import 'package:flutter/widgets.dart';

/// Builds a sliding animation for [child], presumably a piece.
class const MoveAnimation({
  super.key,

  /// The widget (piece) to animate.
  required final Widget child,

  /// Offset to move from in the x axis.
  required final double x,

  /// Offset to move from in the y axis.
  required final double y,
  Duration? duration,
  Curve? curve,
}) extends StatefulWidget {
  /// Duration of the animation.
  final Duration duration = duration ?? const Duration(milliseconds: 250);

  /// Curve to use for the animation.
  final Curve curve = curve ?? Curves.easeInQuad;

  @override
  State<MoveAnimation> createState() => _MoveAnimationState();
}

class _MoveAnimationState extends State<MoveAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: widget.duration,
    vsync: this,
  )..forward();
  late final Animation<Offset> _offsetAnimation =
      Tween<Offset>(
        begin: Offset(widget.x, widget.y),
        end: .zero,
      ).animate(
        CurvedAnimation(
          parent: _controller,
          curve: widget.curve,
        ),
      );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _offsetAnimation,
      child: widget.child,
    );
  }
}
