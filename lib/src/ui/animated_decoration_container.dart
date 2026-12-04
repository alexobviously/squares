import 'package:flutter/widgets.dart';

/// A version of [AnimatedContainer] that only animates its decorations.
class AnimatedDecorationContainer({
  super.key,

  /// Align the [child] within the container.
  final AlignmentGeometry? alignment,

  /// Empty space to inscribe inside the [decoration]. The [child], if any, is
  /// placed inside this padding.
  final EdgeInsetsGeometry? padding,
  Color? color,
  Decoration? decoration,

  /// The decoration to paint in front of the child.
  final Decoration? foregroundDecoration,
  double? width,
  double? height,
  BoxConstraints? constraints,

  /// Empty space to surround the [decoration] and [child].
  final EdgeInsetsGeometry? margin,

  /// The transformation matrix to apply before painting the container.
  final Matrix4? transform,

  /// The alignment of the origin, relative to the size of the container,
  /// if [transform] is specified.
  final AlignmentGeometry? transformAlignment,

  /// The [child] contained by the container.
  final Widget? child,

  /// The clip behavior when [AnimatedDecorationContainer.decoration]
  /// is not null.
  final Clip clipBehavior = .none,
  super.curve,
  required super.duration,
  super.onEnd,
}) extends ImplicitlyAnimatedWidget {
  this
      : assert(margin == null || margin.isNonNegative),
        assert(padding == null || padding.isNonNegative),
        assert(decoration == null || decoration.debugAssertIsValid()),
        assert(constraints == null || constraints.debugAssertIsValid()),
        assert(
          color == null || decoration == null,
          'Cannot provide both a color and a decoration\n'
          'The color argument is just a shorthand for'
          '"decoration: BoxDecoration(color: color)".',
        );

  /// The decoration to paint behind the [child].
  final Decoration? decoration =
      decoration ?? (color != null ? BoxDecoration(color: color) : null);

  /// Additional constraints to apply to the child.
  final BoxConstraints? constraints = (width != null || height != null)
      ? constraints?.tighten(width: width, height: height) ??
          .tightFor(width: width, height: height)
      : constraints;

  @override
  AnimatedWidgetBaseState<AnimatedDecorationContainer> createState() =>
      _AnimatedDecorationContainerState();
}

class _AnimatedDecorationContainerState
    extends AnimatedWidgetBaseState<AnimatedDecorationContainer> {
  DecorationTween? _decoration;
  DecorationTween? _foregroundDecoration;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _decoration = visitor(
      _decoration,
      widget.decoration,
      (dynamic value) => DecorationTween(begin: value as Decoration),
    ) as DecorationTween?;
    _foregroundDecoration = visitor(
      _foregroundDecoration,
      widget.foregroundDecoration,
      (dynamic value) => DecorationTween(begin: value as Decoration),
    ) as DecorationTween?;
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> animation = this.animation;
    return Container(
      alignment: widget.alignment,
      padding: widget.padding,
      decoration: _decoration?.evaluate(animation),
      foregroundDecoration: _foregroundDecoration?.evaluate(animation),
      constraints: widget.constraints,
      margin: widget.margin,
      transform: widget.transform,
      transformAlignment: widget.transformAlignment,
      clipBehavior: widget.clipBehavior,
      child: widget.child,
    );
  }
}
