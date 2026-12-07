import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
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

  /// Visual and layout configuration for visible piece selectors.
  final PieceSelectorConfig pieceSelectorConfig = .standard,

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

  /// Called when the user taps outside a visible piece selector to dismiss it.
  final VoidCallback? onDismissPieceSelector,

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

  /// If true, falls back to [PieceAnimation.diff] whenever the board changes
  /// without explicit [BoardState.animations] or a last move.
  final bool animateDiff = false,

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
}) extends StatefulWidget {
  @override
  State<BoardWidget> createState() => _BoardWidgetState();
}

class _BoardDragCoordinator {
  bool lastDropRejected = false;
}

class const _BoardDragScope({
  required final _BoardDragCoordinator coordinator,
  required super.child,
}) extends InheritedWidget {
  static _BoardDragCoordinator? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_BoardDragScope>()?.coordinator;

  @override
  bool updateShouldNotify(covariant _BoardDragScope oldWidget) =>
      coordinator != oldWidget.coordinator;
}

class _BoardWidgetState extends State<BoardWidget> {
  final _BoardDragCoordinator _dragCoordinator = _BoardDragCoordinator();

  void _onPointerDown(PointerDownEvent event, double squareSize) {
    if (event.kind == .mouse && event.buttons != kPrimaryMouseButton) {
      return;
    }
    final file = (event.localPosition.dx / squareSize).floor();
    final rank = (event.localPosition.dy / squareSize).floor();
    if (file >= 0 &&
        file < widget.size.h &&
        rank >= 0 &&
        rank < widget.size.v) {
      widget.onTap?.call(
        widget.size.denseSquare(rank, file, widget.state.orientation),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.size.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          double squareSize = constraints.maxWidth / widget.size.h;
          return _BoardDragScope(
            coordinator: _dragCoordinator,
            child: BoardScope(
              squareSize: squareSize,
              size: widget.size,
              orientation: widget.state.orientation,
              child: Stack(
                children: [
                  Listener(
                    behavior: .opaque,
                    onPointerDown: widget.onTap == null
                        ? null
                        : (event) => _onPointerDown(event, squareSize),
                    child: Stack(
                      children: [
                        ?widget.background,
                        BoardBackground(
                          config: widget.backgroundConfig,
                          size: widget.size,
                          orientation: widget.state.orientation,
                          theme: widget.theme,
                          highlights: generateHighlights(
                            state: widget.state,
                            selection: widget.selection,
                            target: widget.target,
                            playState: widget.playState,
                          ),
                          markers: generateMarkers(
                            state: widget.state,
                            squares: widget.markers,
                            colour: widget.playState != .theirTurn
                                ? .selected
                                : .premove,
                          ),
                          markerTheme: widget.markerTheme,
                          blockedSquares:
                              widget.pieceSet.pieces.containsKey('*')
                              ? const {}
                              : {
                                  for (
                                    int i = 0;
                                    i < widget.state.board.length;
                                    i++
                                  )
                                    if (widget.state.board[i] == '*') i,
                                },
                        ),
                        if (widget.labelConfig.showLabels)
                          LabelOverlay(
                            config: widget.labelConfig,
                            size: widget.size,
                            orientation: widget.state.orientation,
                            theme: widget.theme,
                          ),
                        BoardTargets(
                          size: widget.size,
                          orientation: widget.state.orientation,
                          validateDrag: widget.validateDrag,
                          acceptDrag: widget.acceptDrag,
                          feedback: widget.dragTargetFeedback,
                        ),
                        ...widget.underlays,
                        BoardPieces(
                          pieceSet: widget.pieceSet,
                          state: widget.state,
                          size: widget.size,
                          draggable: widget.draggable,
                          dragFeedbackSize: widget.dragFeedbackSize,
                          dragFeedbackOffset: widget.dragFeedbackOffset,
                          onDragCancelled: widget.onDragCancel,
                          animatePieces: widget.animatePieces,
                          animateDiff: widget.animateDiff,
                          animationDuration: widget.animationDuration,
                          animationCurve: widget.animationCurve,
                          ignoreGestures: widget.externalDrag,
                          piecePadding: widget.piecePadding,
                          dragPermissions: widget.dragPermissions,
                        ),
                        ...widget.overlays,
                      ],
                    ),
                  ),
                  if (widget.pieceSelectors.isNotEmpty &&
                      (widget.pieceSelectorConfig.dismissOnScrimTap ||
                          widget.pieceSelectorConfig.scrimColor != null))
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: .opaque,
                        onTap: widget.pieceSelectorConfig.dismissOnScrimTap
                            ? widget.onDismissPieceSelector
                            : null,
                        child: ColoredBox(
                          color:
                              widget.pieceSelectorConfig.scrimColor ??
                              const Color(0x00000000),
                        ),
                      ),
                    ),
                  for (PieceSelectorData data in widget.pieceSelectors)
                    PositionedPieceSelector(
                      data: data,
                      boardState: widget.state,
                      boardSize: widget.size,
                      theme: widget.theme,
                      markerTheme: widget.markerTheme,
                      pieceSet: widget.pieceSet,
                      squareSize: squareSize,
                      config: widget.pieceSelectorConfig,
                      onTap: (i) => widget.onPieceSelected?.call(data, i),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
