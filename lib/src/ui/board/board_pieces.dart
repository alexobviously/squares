part of 'board.dart';

/// The piece layer for a board. Positions widgets only for occupied squares.
class const BoardPieces({
  super.key,

  /// The set of widgets to use for pieces on the board.
  required final PieceSet pieceSet,

  /// The state of the board - which pieces are on which squares, etc.
  required final BoardState state,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Are the pieces draggable?
  final bool draggable = true,

  /// The size of pieces being dragged will be multiplied by this.
  /// 1.5 is a good value for mobile, but 1.0 is preferable for web.
  final double dragFeedbackSize = 2.0,

  /// A vector to offset the position of dragged pieces by, relative to the size of the piece.
  /// No offset is recommended for web, and Offset(0,-1) for mobile, in which case
  /// the bottom of the piece will be anchored to the finger.
  final Offset dragFeedbackOffset = const Offset(0.0, -1.0),

  /// If true and there is a last move, it will be animated.
  final bool animatePieces = true,

  /// How long move animations take to play.
  final Duration animationDuration = Squares.defaultAnimationDuration,

  /// Animation curve for piece movements.
  /// Defaults to [Curves.easeInQuad].
  final Curve animationCurve = Squares.defaultAnimationCurve,

  /// Called when a piece is tapped.
  final void Function(int)? onTap,

  /// Called when a drag is started.
  final void Function(int)? onDragStarted,

  /// Called when a drag is cancelled.
  final void Function(int)? onDragCancelled,

  /// Called when a drag ends, i.e. a piece was dropped on a target.
  final void Function(int)? onDragEnd,

  /// If set to true, all gestures will be ignored by this layer.
  /// Generally useful if you have an external drag (e.g. from a hand) happening.
  final bool ignoreGestures = false,

  /// Padding to add on every side of a piece, relative to the size of the
  /// square it is on. For example, 0.05 will add 5% padding to each side.
  final double piecePadding = 0.0,

  /// Which players' pieces we can drag.
  final PlayerSet dragPermissions = .both,
}) extends StatefulWidget {
  @override
  State<BoardPieces> createState() => _BoardPiecesState();
}

class _BoardPiecesState extends State<BoardPieces> {
  int? currentDrag;
  bool animate = true;
  bool afterDrag = false; // track drags so they're not animated

  @override
  void didUpdateWidget(covariant BoardPieces oldWidget) {
    // Only animate when the board position actually changes (not on orientation
    // flips or selection updates) and not immediately after a drag.
    animate =
        !listEquals(oldWidget.state.board, widget.state.board) && !afterDrag;
    afterDrag = false;
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: widget.ignoreGestures,
      child: BoardLayoutBuilder(
        size: widget.size,
        builder: (context, squareSize) {
          final board = widget.state.board;
          final count = board.length < widget.size.numSquares
              ? board.length
              : widget.size.numSquares;
          return SizedBox(
            width: squareSize * widget.size.h,
            height: squareSize * widget.size.v,
            child: Stack(
              clipBehavior: .none,
              children: [
                for (int id = 0; id < count; id++)
                  if (board[id].isNotEmpty)
                    _positionedPiece(context, id, board[id], squareSize),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _positionedPiece(
    BuildContext context,
    int id,
    String symbol,
    double squareSize,
  ) {
    int rank = id ~/ widget.size.h;
    int file = id % widget.size.h;
    if (widget.state.orientation == .black) {
      rank = widget.size.v - rank - 1;
      file = widget.size.h - file - 1;
    }

    final Colour player = playerForPiece(symbol);
    final bool draggable =
        widget.draggable && widget.dragPermissions.forPlayer(player);
    final p = SizedBox(
      width: squareSize,
      height: squareSize,
      child: Padding(
        padding: .all(widget.piecePadding * squareSize),
        child: PieceWidget(
          draggable: currentDrag != null ? currentDrag == id : draggable,
          interactible: currentDrag == null || currentDrag == id,
          dragFeedbackSize: widget.dragFeedbackSize,
          dragFeedbackOffset: widget.dragFeedbackOffset,
          move: PartialMove(
            from: id,
            piece: symbol,
          ),
          onTap: widget.onTap != null ? () => widget.onTap!(id) : null,
          onDragStarted: () => _onDragStarted(id),
          onDragCancelled: () => _onDragCancelled(id),
          onDragEnd: (details) => _onDragEnd(id, details),
          child: widget.pieceSet.piece(context, symbol),
        ),
      ),
    );

    Widget child = p;
    if (widget.state.lastTo == id &&
        widget.state.lastFrom != null &&
        widget.state.lastFrom != Squares.hand &&
        widget.animatePieces &&
        animate) {
      int orientation = widget.state.orientation == .white ? 1 : -1;
      child = MoveAnimation(
        x:
            -widget.size
                .fileDiff(widget.state.lastFrom!, widget.state.lastTo!)
                .toDouble() *
            orientation,
        y:
            widget.size
                .rankDiff(widget.state.lastFrom!, widget.state.lastTo!)
                .toDouble() *
            orientation,
        duration: widget.animationDuration,
        curve: widget.animationCurve,
        child: p,
      );
    }

    return Positioned(
      key: ValueKey(id),
      left: file * squareSize,
      top: rank * squareSize,
      width: squareSize,
      height: squareSize,
      child: child,
    );
  }

  void _onDragStarted(int id) {
    _BoardDragScope.maybeOf(context)?.lastDropRejected = false;
    setState(() => currentDrag = id);
    widget.onDragStarted?.call(id);
  }

  void _onDragCancelled(int id) {
    setState(() => currentDrag = null);
    widget.onDragCancelled?.call(id);
  }

  void _onDragEnd(int id, DraggableDetails details) {
    final coordinator = _BoardDragScope.maybeOf(context);
    final rejected = coordinator?.lastDropRejected ?? false;
    coordinator?.lastDropRejected = false;
    setState(() {
      currentDrag = null;
      if (details.wasAccepted && !rejected) afterDrag = true;
    });
    if (rejected) {
      widget.onDragCancelled?.call(id);
    }
    widget.onDragEnd?.call(id);
  }
}
