import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

part 'board_background.dart';
part 'board_builder.dart';
part 'board_pieces.dart';
part 'board_scope.dart';
part 'board_targets.dart';

/// The visual representation of the board. Can be used by itself to simply display
/// a board, or in conjunction with [BoardController] or some other wrapper to
/// manage its state and handle interactions.
class const BoardWidget({
  super.key,

  /// The state of the board - which pieces are on which squares, etc.
  required final BoardState state,

  /// The state of the game, from the perspective of the player.
  final PlayState playState = .observing,

  /// The set of widgets to use for pieces on the board.
  required final PieceSet pieceSet,

  /// Colour scheme for the board.
  final BoardTheme theme = .blueGrey,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Widget builders for the various types of square markers used.
  final MarkerTheme markerTheme = .basic,

  /// The currently selected square index.
  final int? selection,

  /// The currently selected target square index (for premoves).
  final int? target,

  /// Configuration of visible piece selectors (for promo and gating).
  final List<PieceSelectorData> pieceSelectors = const [],

  /// Whether pieces should be draggable or not.
  final bool draggable = true,

  /// The size of pieces being dragged will be multiplied by this.
  /// 1.5 is a good value for mobile, but 1.0 is preferable for web.
  final double dragFeedbackSize = 2.0,

  /// A vector to offset the position of dragged pieces by, relative to the size of the piece.
  /// No offset is recommended for web, and Offset(0,-1) for mobile, in which case
  /// the bottom of the piece will be anchored to the finger.
  final Offset dragFeedbackOffset = const Offset(0.0, -1.0),

  /// Which players' pieces we can drag.
  final PlayerSet dragPermissions = .both,

  /// Builds feedback for squares being hovered over by a dragged piece.
  final DragTargetFeedback? dragTargetFeedback,

  /// Called when a square is tapped.
  final void Function(int)? onTap,

  /// Called when a piece selector receives user input.
  final void Function(PieceSelectorData data, int i)? onPieceSelected,

  /// Called when a piece drag is cancelled.
  final void Function(int)? onDragCancel,

  /// Called when a piece moves over a new square. This includes external pieces,
  /// such as those that came from hands.
  final bool Function(PartialMove, int)? validateDrag,

  /// Called when a square accepts a piece dragged onto it.
  final void Function(PartialMove, int)? acceptDrag,

  /// A list of highlighted square indices. Usually this will correspond to squares
  /// that the selected piece can move to.
  final List<int> markers = const [],

  /// If true and there is a last move, it will be animated.
  final bool animatePieces = true,

  /// How long move animations take to play.
  final Duration animationDuration = Squares.defaultAnimationDuration,

  /// Animation curve for piece movements.
  /// Defaults to [Curves.easeInQuad].
  final Curve animationCurve = Squares.defaultAnimationCurve,

  /// A list of widgets that will be inserted between the board background and
  /// the piece layer. Ensure these don't absorb any gestures to preserve board
  /// behaviour.
  final List<Widget> underlays = const [],

  /// A list of widgets that will be inserted on top of the piece layer, but
  /// below any visible piece selectors. Ensure these don't absorb any gestures
  /// to preserve board behaviour.
  final List<Widget> overlays = const [],

  /// Set this to true if an external drag is in progress.
  /// When true, this disables the gesture detectors on the piece layer,
  /// allowing external drags to land.
  final bool externalDrag = false,

  /// Configuration for the rank and file labels on the board.
  /// Set this to LabelConfig.disabled to hide them entirely.
  final LabelConfig labelConfig = .standard,

  /// Configuration for the background. Determines which squares to draw, and
  /// allows an opacity for squares to be defined.
  final BackgroundConfig backgroundConfig = .standard,

  /// A widget to be placed behind everything on the board.
  /// Useful for games with backgrounds like Xiangqi.
  /// If you use this then you need to either set [backgroundConfig] or set the colour
  /// of the basic squares in [theme] to transparent.
  final Widget? background,

  /// Padding to add on every side of a piece, relative to the size of the
  /// square it is on. For example, 0.05 will add 5% padding to each side.
  final double piecePadding = 0.0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: size.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          double squareSize = constraints.maxWidth / size.h;
          return BoardScope(
            squareSize: squareSize,
            size: size,
            orientation: state.orientation,
            child: Stack(
              children: [
                ?background,
                BoardBackground(
                  config: backgroundConfig,
                  size: size,
                  orientation: state.orientation,
                  theme: theme,
                  highlights: generateHighlights(
                    state: state,
                    selection: selection,
                    target: target,
                    playState: playState,
                  ),
                  markers: generateMarkers(
                    state: state,
                    squares: markers,
                    colour: playState != .theirTurn ? .selected : .premove,
                  ),
                  markerTheme: markerTheme,
                ),
                if (labelConfig.showLabels)
                  LabelOverlay(
                    config: labelConfig,
                    size: size,
                    orientation: state.orientation,
                    theme: theme,
                  ),
                BoardTargets(
                  size: size,
                  orientation: state.orientation,
                  onTap: onTap,
                  validateDrag: validateDrag,
                  acceptDrag: acceptDrag,
                  feedback: dragTargetFeedback,
                ),
                ...underlays,
                BoardPieces(
                  pieceSet: pieceSet,
                  state: state,
                  size: size,
                  draggable: draggable,
                  dragFeedbackSize: dragFeedbackSize,
                  dragFeedbackOffset: dragFeedbackOffset,
                  onTap: onTap,
                  onDragStarted: onTap,
                  onDragCancelled: onDragCancel,
                  animatePieces: animatePieces,
                  animationDuration: animationDuration,
                  animationCurve: animationCurve,
                  ignoreGestures: externalDrag,
                  piecePadding: piecePadding,
                  dragPermissions: dragPermissions,
                ),
                ...overlays,
                for (PieceSelectorData data in pieceSelectors)
                  PositionedPieceSelector(
                    data: data,
                    boardState: state,
                    boardSize: size,
                    theme: theme,
                    pieceSet: pieceSet,
                    squareSize: squareSize,
                    onTap: (i) => onPieceSelected?.call(data, i),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
