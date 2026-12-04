import 'package:flutter/widgets.dart';

// So we don't need to import the one from material.

/// Shape of a [PieceBadge].
enum BadgeShape { circle, square }

/// Positioning configuration for a [PieceBadge] relative to its child.
class const BadgePosition({
  final double? top,
  final double? bottom,
  final double? start,
  final double? end,
}) {
  const new topEnd({
    double top = -4,
    double end = -4,
  }) : this(top: top, end: end);

  const new topStart({
    double top = -4,
    double start = -4,
  }) : this(top: top, start: start);

  const new bottomEnd({
    double bottom = -4,
    double end = -4,
  }) : this(bottom: bottom, end: end);

  const new bottomStart({
    double bottom = -4,
    double start = -4,
  }) : this(bottom: bottom, start: start);
}

/// Visual styling for a [PieceBadge].
class const BadgeStyle({
  /// Background colour of the badge.
  final Color badgeColor = const Color(0xffe53935),

  /// Internal padding around the badge content.
  final EdgeInsetsGeometry padding = const EdgeInsets.all(5.0),

  /// Border radius applied when [shape] is [BadgeShape.square].
  final BorderRadius borderRadius = .zero,

  /// Shape of the badge.
  final BadgeShape shape = .circle,

  /// Optional border around the badge.
  final BorderSide borderSide = .none,

  /// Text style applied to text inside the badge content.
  final TextStyle textStyle = const TextStyle(
    color: Color(0xffffffff),
    fontSize: 12,
    height: 1.0,
  ),

  /// Optional drop shadows for the badge.
  final List<BoxShadow>? boxShadow = const [
    BoxShadow(
      color: Color(0x33000000),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ],
});

/// A lightweight, Material-free badge widget overlaid on [child].
class const PieceBadge({
  super.key,

  /// The widget the badge is attached to.
  required final Widget child,

  /// The content rendered inside the badge.
  required final Widget badgeContent,

  /// Where to position the badge relative to [child].
  final BadgePosition position = const .topEnd(),

  /// Visual styling for the badge.
  final BadgeStyle style = const .new(),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Border? border = style.borderSide == .none
        ? null
        : .fromBorderSide(style.borderSide);

    return Stack(
      clipBehavior: .none,
      alignment: .center,
      children: [
        child,
        PositionedDirectional(
          top: position.top,
          bottom: position.bottom,
          start: position.start,
          end: position.end,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: style.badgeColor,
                shape: style.shape == .circle ? .circle : .rectangle,
                borderRadius: style.shape == .square
                    ? style.borderRadius
                    : null,
                border: border,
                boxShadow: style.boxShadow,
              ),
              child: Padding(
                padding: style.padding,
                child: DefaultTextStyle.merge(
                  style: style.textStyle,
                  child: badgeContent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
