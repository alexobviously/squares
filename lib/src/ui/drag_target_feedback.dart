import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// Defines a builder function for a widget that will be displayed when a piece
/// is dragged over a square.
abstract class const DragTargetFeedback() {
  Widget? build({
    required BuildContext context,
    required int id,
    required double squareSize,
    required List<PartialMove?> accepted,
    required List<dynamic> rejected,
  });
}

/// Build your own feedback!
class const CustomDragTargetFeedback({
  required final Widget Function({
    required BuildContext context,
    required int id,
    required double squareSize,
    required List<PartialMove?> accepted,
    required List<dynamic> rejected,
  }) builder,
}) implements DragTargetFeedback {
  @override
  Widget? build({
    required BuildContext context,
    required int id,
    required double squareSize,
    required List<PartialMove?> accepted,
    required List<dynamic> rejected,
  }) {
    return builder(
      context: context,
      id: id,
      squareSize: squareSize,
      accepted: accepted,
      rejected: rejected,
    );
  }
}

/// Displays single widgets depending on whether a drag is valid or not.
class const SimpleDragTargetFeedback({
  final Widget? none,
  final Widget? valid,
  final Widget? invalid,
}) implements DragTargetFeedback {
  @override
  Widget? build({
    required BuildContext context,
    required int id,
    required double squareSize,
    required List<PartialMove?> accepted,
    required List<dynamic> rejected,
  }) {
    return switch ((accepted.isNotEmpty, rejected.isNotEmpty)) {
      (true, false) => valid,
      (false, true) => invalid,
      _ => none,
    };
  }
}

/// Displays simple containers with colours depending on whether a drag is
/// valid or not.
class ColourDragTargetFeedback({
  Color? none,
  Color? valid,
  Color? invalid,
  BoxShape shape = .rectangle,
  EdgeInsetsGeometry? margin,
}) extends SimpleDragTargetFeedback {
  this : super(
          none: none == null
              ? null
              : Container(
                  margin: margin,
                  decoration: BoxDecoration(color: none, shape: shape),
                ),
          valid: valid == null
              ? null
              : Container(
                  margin: margin,
                  decoration: BoxDecoration(color: valid, shape: shape),
                ),
          invalid: invalid == null
              ? null
              : Container(
                  margin: margin,
                  decoration: BoxDecoration(color: invalid, shape: shape),
                ),
        );

  /// Uses colours from [theme].
  factory fromTheme({
    BoardTheme theme = .blueGrey,
    BoxShape shape = .rectangle,
    EdgeInsetsGeometry? margin,
  }) =>
      ColourDragTargetFeedback(
        valid: theme.selected.withValues(alpha: 0.2),
        invalid: theme.check.withValues(alpha: 0.1),
        shape: shape,
        margin: margin,
      );
}
