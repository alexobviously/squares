part of 'piece_animation.dart';

/// Slides the piece at [to] from [from] across the board.
class const SlideAnimation({
  /// Dense origin square index.
  required final int from,

  /// Dense destination square index.
  required final int to,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  this : super(square: to);

  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) {
    final orientation = info.orientation == .white ? 1.0 : -1.0;
    final dx = -info.size.fileDiff(from, to).toDouble() * orientation;
    final dy = info.size.rankDiff(from, to).toDouble() * orientation;
    final offsetAnimation = Tween<Offset>(
      begin: Offset(dx, dy),
      end: .zero,
    ).animate(progress);
    return SlideTransition(
      position: offsetAnimation,
      child: child,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlideAnimation &&
          from == other.from &&
          to == other.to &&
          duration == other.duration &&
          curve == other.curve;

  @override
  int get hashCode => Object.hash(runtimeType, from, to, duration, curve);
}
