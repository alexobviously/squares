part of 'piece_animation.dart';

/// Fades and subtly scales in a newly dropped or gated piece at [square].
class const DropAnimation({
  required super.square,

  /// Initial scale factor at the start of the drop.
  final double startScale = 0.4,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  @override
  Curve effectiveCurve(Curve defaultCurve) => curve ?? Curves.easeOutBack;

  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) {
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final t = progress.value;
        final scale = startScale + (1.0 - startScale) * t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DropAnimation &&
          square == other.square &&
          startScale == other.startScale &&
          duration == other.duration &&
          curve == other.curve;

  @override
  int get hashCode =>
      Object.hash(runtimeType, square, startScale, duration, curve);
}
