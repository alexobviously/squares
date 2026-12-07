part of 'board.dart';

// Just an optimisation.

/// Shares computed board layout metrics (such as [squareSize]) down the widget
/// tree so child layers and overlays avoid redundant [LayoutBuilder]s while
/// still working standalone when rendered outside a [BoardWidget].
class const BoardScope({
  super.key,
  required final double squareSize,
  required final BoardSize size,
  required final Colour orientation,
  required super.child,
}) extends InheritedWidget {
  /// Returns the nearest ancestor [BoardScope], or null if this widget is
  /// rendered standalone outside a [BoardWidget].
  static BoardScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BoardScope>();

  @override
  bool updateShouldNotify(covariant BoardScope oldWidget) =>
      squareSize != oldWidget.squareSize ||
      size != oldWidget.size ||
      orientation != oldWidget.orientation;
}

/// Provides the computed [squareSize] for a board of [size].
///
/// When placed inside a [BoardWidget], reads [squareSize] in O(1) from the
/// ancestor [BoardScope] without creating a nested [LayoutBuilder]. When
/// rendered standalone outside a [BoardWidget], falls back to [AspectRatio] +
/// [LayoutBuilder].
class const BoardLayoutBuilder({
  super.key,
  final BoardSize size = .standard,
  required final Widget Function(BuildContext context, double squareSize)
  builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scope = BoardScope.maybeOf(context);
    if (scope != null && scope.size == size) {
      return builder(context, scope.squareSize);
    }

    return AspectRatio(
      aspectRatio: size.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) =>
            builder(context, constraints.maxWidth / size.h),
      ),
    );
  }
}
