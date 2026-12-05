part of 'piece_animation.dart';

/// Fades out a departed [piece] at [square] (e.g. a captured or en passant
/// victim).
class const FadeOutAnimation({
  required super.square,
  required String super.piece,

  /// Final scale factor at the end of the fade.
  final double endScale = 0.85,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  @override
  Curve effectiveCurve(Curve defaultCurve) => curve ?? Curves.easeOut;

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
        final t = progress.value.clamp(0.0, 1.0);
        final scale = 1.0 + (endScale - 1.0) * t;
        return Opacity(
          opacity: 1.0 - t,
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
      other is FadeOutAnimation &&
          square == other.square &&
          piece == other.piece &&
          endScale == other.endScale &&
          duration == other.duration &&
          curve == other.curve;

  @override
  int get hashCode =>
      Object.hash(runtimeType, square, piece, endScale, duration, curve);
}
