part of 'board.dart';

/// The piece layer for a board. Contains pieces and empty boxes.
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
      child: BoardBuilder(
        size: widget.size,
        builder: (rank, file, squareSize) =>
            _piece(context, rank, file, squareSize),
      ),
    );
  }

  Widget _piece(BuildContext context, int rank, int file, double squareSize) {
    int id = widget.size.denseSquare(rank, file, widget.state.orientation);
    String symbol =
        widget.state.board.length > id ? widget.state.board[id] : '';
    Widget piece = symbol.isNotEmpty
        ? widget.pieceSet.piece(context, symbol)
        : Container();
    Colour? player = symbol.isEmpty
        ? null
        : symbol.toLowerCase() == symbol
            ? .black
            : .white;
    bool draggable = widget.draggable &&
        player != null &&
        widget.dragPermissions.forPlayer(player);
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
          onTap: () => widget.onTap?.call(id),
          onDragStarted: () => _onDragStarted(id),
          onDragCancelled: () => _onDragCancelled(id),
          onDragEnd: (details) => _onDragEnd(id, details),
          child: piece,
        ),
      ),
    );
    if (widget.state.lastTo == id &&
        widget.state.lastFrom != Squares.hand &&
        symbol.isNotEmpty &&
        widget.animatePieces &&
        animate) {
      int orientation = widget.state.orientation == .white ? 1 : -1;
      return MoveAnimation(
        x: -widget.size
                .fileDiff(widget.state.lastFrom!, widget.state.lastTo!)
                .toDouble() *
            orientation,
        y: widget.size
                .rankDiff(widget.state.lastFrom!, widget.state.lastTo!)
                .toDouble() *
            orientation,
        duration: widget.animationDuration,
        curve: widget.animationCurve,
        child: p,
      );
    }
    return p;
  }

  void _onDragStarted(int id) {
    setState(() => currentDrag = id);
    widget.onDragStarted?.call(id);
  }

  void _onDragCancelled(int id) {
    setState(() => currentDrag = null);
    widget.onDragCancelled?.call(id);
  }

  void _onDragEnd(int id, DraggableDetails details) {
    setState(() {
      currentDrag = null;
      if (details.wasAccepted) afterDrag = true;
    });
    widget.onDragEnd?.call(id);
  }
}
