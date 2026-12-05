import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

part 'drop_animation.dart';
part 'explode_animation.dart';
part 'fade_out_animation.dart';
part 'piece_animation_diff.dart';
part 'slide_animation.dart';

/// Builder signature for [CustomPieceAnimation].
typedef PieceAnimationBuilder = Widget Function(
  BuildContext context,
  Animation<double> progress,
  Widget child,
  PieceAnimationContext info,
);

/// Factory for a sliding piece animation in [PieceAnimation.diff].
typedef SlideAnimationFactory = PieceAnimation Function(
  int from,
  int to,
  String piece,
);

/// Factory for an appearing or disappearing piece animation in
/// [PieceAnimation.diff].
typedef SquareAnimationFactory = PieceAnimation Function(
  int square,
  String piece,
);

/// Geometry and default timing passed to [PieceAnimation.build].
class const PieceAnimationContext({
  /// Dimensions of the board.
  required final BoardSize size,

  /// Current board orientation.
  required final Colour orientation,

  /// Pixel size of a single square.
  required final double squareSize,

  /// Default duration configured on [BoardPieces] / [BoardWidget].
  required final Duration defaultDuration,

  /// Default curve configured on [BoardPieces] / [BoardWidget].
  required final Curve defaultCurve,
});

/// Base class for piece animations rendered by [BoardPieces].
///
/// Subclass this — or use [CustomPieceAnimation] for an inline builder — to
/// implement custom animations for variant moves, captures, drops, or special
/// effects.
///
/// When [piece] is null, the animation wraps the live piece currently occupying
/// [square]. When [piece] is non-null, [BoardPieces] mounts a transient overlay
/// widget for that departed piece (e.g. a captured or exploded piece) and
/// removes it automatically once the animation completes.
abstract class const PieceAnimation({
  /// Dense square index this animation is anchored to.
  required final int square,

  /// Optional piece symbol for a departed piece that is no longer present on
  /// [BoardState.board] (such as a captured or exploded piece).
  final String? piece,

  /// Optional duration override for this animation.
  final Duration? duration,

  /// Optional curve override for this animation.
  final Curve? curve,
}) {
  /// Whether this animation renders a transient departed piece rather than
  /// wrapping a live piece currently on the board.
  bool get isTransient => piece != null;

  /// Effective duration for this animation given [defaultDuration].
  Duration effectiveDuration(Duration defaultDuration) =>
      duration ?? defaultDuration;

  /// Effective curve for this animation given [defaultCurve].
  Curve effectiveCurve(Curve defaultCurve) => curve ?? defaultCurve;

  /// Builds the animated widget for [child], driven by [progress] (`0.0 -> 1.0`).
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  );

  /// Computes a list of [PieceAnimation]s that transitions [from] into [to]
  /// without needing a move object — useful for undos, PGN scrubbing, puzzle
  /// transitions, and arbitrary board setup changes.
  ///
  /// Vanished and newly-appeared squares sharing the same piece symbol are
  /// greedily paired by shortest distance into [SlideAnimation]s (customisable
  /// via [onSlide]). Leftover vanished pieces become [FadeOutAnimation]s
  /// ([onRemove]) and leftover appeared pieces become [DropAnimation]s
  /// ([onAppear]).
  static List<PieceAnimation> diff(
    List<String> from,
    List<String> to, {
    BoardSize size = .standard,
    SlideAnimationFactory? onSlide,
    SquareAnimationFactory? onAppear,
    SquareAnimationFactory? onRemove,
  }) => _diffBoardAnimations(
    from,
    to,
    size: size,
    onSlide: onSlide,
    onAppear: onAppear,
    onRemove: onRemove,
  );
}

/// Inline custom [PieceAnimation] driven by a user-supplied [builder].
///
/// Works for both live pieces (`piece == null`) and transient departed pieces
/// (`piece != null`).
class const CustomPieceAnimation({
  required super.square,
  super.piece,
  required final PieceAnimationBuilder builder,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) => builder(context, progress, child, info);
}
