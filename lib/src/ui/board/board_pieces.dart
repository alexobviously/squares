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

  /// If true, falls back to [PieceAnimation.diff] whenever the board changes
  /// without explicit [BoardState.animations] or a last move (useful for
  /// arbitrary position transitions, puzzles, and board editors).
  final bool animateDiff = false,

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

class _BoardPiecesState extends State<BoardPieces>
    with SingleTickerProviderStateMixin {
  int? currentDrag;
  int? _lastDraggedFrom;
  bool afterDrag = false; // track drags so the dragged piece isn't re-animated

  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_onAnimationStatus);
  List<PieceAnimation> _activeAnimations = const [];
  Duration _batchDuration = .zero;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == .completed && _activeAnimations.isNotEmpty) {
      setState(() => _activeAnimations = const []);
    }
  }

  @override
  void didUpdateWidget(covariant BoardPieces oldWidget) {
    final boardChanged = !listEquals(oldWidget.state.board, widget.state.board);
    final explicitChanged =
        widget.state.animations.isNotEmpty &&
        !listEquals(oldWidget.state.animations, widget.state.animations);

    if (widget.animatePieces && (boardChanged || explicitChanged)) {
      final List<PieceAnimation> candidates;
      if (widget.state.animations.isNotEmpty) {
        candidates = widget.state.animations;
      } else if (boardChanged &&
          widget.state.lastFrom != null &&
          widget.state.lastTo != null &&
          widget.state.lastFrom != Squares.hand) {
        candidates = [
          SlideAnimation(
            from: widget.state.lastFrom!,
            to: widget.state.lastTo!,
          ),
        ];
      } else if (boardChanged && widget.animateDiff) {
        candidates = PieceAnimation.diff(
          oldWidget.state.board,
          widget.state.board,
          size: widget.size,
        );
      } else {
        candidates = const [];
      }

      // Skip sliding the piece the user physically dragged, while still
      // playing companion animations (castling rook, captures, explosions).
      final resolved = afterDrag
          ? candidates
                .where(
                  (a) =>
                      a is! SlideAnimation ||
                      (_lastDraggedFrom != null && a.from != _lastDraggedFrom),
                )
                .toList()
          : candidates;

      _playAnimations(resolved);
    } else if (!widget.animatePieces && _activeAnimations.isNotEmpty) {
      _controller.stop();
      _activeAnimations = const [];
    }

    afterDrag = false;
    _lastDraggedFrom = null;
    super.didUpdateWidget(oldWidget);
  }

  void _playAnimations(List<PieceAnimation> animations) {
    if (animations.isEmpty) {
      _controller.stop();
      _activeAnimations = const [];
      return;
    }

    Duration maxDuration = .zero;
    for (final anim in animations) {
      final d = anim.effectiveDuration(widget.animationDuration);
      if (d > maxDuration) maxDuration = d;
    }

    if (maxDuration <= .zero) {
      _controller.stop();
      _activeAnimations = const [];
      return;
    }

    _activeAnimations = animations;
    _batchDuration = maxDuration;
    _controller.duration = maxDuration;
    _controller.forward(from: 0.0);
  }

  Animation<double> _progressFor(PieceAnimation anim) {
    final d = anim.effectiveDuration(widget.animationDuration);
    final end = _batchDuration.inMicroseconds > 0
        ? (d.inMicroseconds / _batchDuration.inMicroseconds).clamp(0.0, 1.0)
        : 1.0;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(
        0.0,
        end,
        curve: anim.effectiveCurve(widget.animationCurve),
      ),
    );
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

          final animInfo = PieceAnimationContext(
            size: widget.size,
            orientation: widget.state.orientation,
            squareSize: squareSize,
            defaultDuration: widget.animationDuration,
            defaultCurve: widget.animationCurve,
          );

          final liveAnims = <int, PieceAnimation>{};
          final belowTransient = <PieceAnimation>[];
          final aboveTransient = <PieceAnimation>[];
          for (final anim in _activeAnimations) {
            if (anim.square < 0 || anim.square >= widget.size.numSquares) {
              continue;
            }
            if (anim.isTransient) {
              if (anim is ExplodeAnimation) {
                aboveTransient.add(anim);
              } else {
                belowTransient.add(anim);
              }
            } else {
              liveAnims[anim.square] = anim;
            }
          }

          final hideBlockers = !widget.pieceSet.pieces.containsKey('*');
          final staticPieces = <Widget>[];
          final animatedPieces = <Widget>[];
          for (int id = 0; id < count; id++) {
            final symbol = board[id];
            if (symbol.isEmpty || (hideBlockers && symbol == '*')) continue;
            final anim = liveAnims[id];
            final positioned = _positionedPiece(
              context,
              id,
              symbol,
              squareSize,
              anim,
              animInfo,
            );
            if (anim != null) {
              animatedPieces.add(positioned);
            } else {
              staticPieces.add(positioned);
            }
          }

          return SizedBox(
            width: squareSize * widget.size.h,
            height: squareSize * widget.size.v,
            child: Stack(
              clipBehavior: .none,
              children: [
                for (int i = 0; i < belowTransient.length; i++)
                  _positionedTransient(
                    context,
                    belowTransient[i],
                    i,
                    squareSize,
                    animInfo,
                  ),
                ...staticPieces,
                ...animatedPieces,
                for (int i = 0; i < aboveTransient.length; i++)
                  _positionedTransient(
                    context,
                    aboveTransient[i],
                    belowTransient.length + i,
                    squareSize,
                    animInfo,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  (double, double) _squareOffset(int id, double squareSize) {
    int rank = id ~/ widget.size.h;
    int file = id % widget.size.h;
    if (widget.state.orientation == .black) {
      rank = widget.size.v - rank - 1;
      file = widget.size.h - file - 1;
    }
    return (file * squareSize, rank * squareSize);
  }

  Widget _positionedTransient(
    BuildContext context,
    PieceAnimation anim,
    int index,
    double squareSize,
    PieceAnimationContext animInfo,
  ) {
    final (left, top) = _squareOffset(anim.square, squareSize);
    final pieceChild = SizedBox(
      width: squareSize,
      height: squareSize,
      child: Padding(
        padding: .all(widget.piecePadding * squareSize),
        child: FittedBox(
          child: widget.pieceSet.piece(context, anim.piece!),
        ),
      ),
    );
    return Positioned(
      key: ValueKey(('transient', index, anim.square, anim.piece)),
      left: left,
      top: top,
      width: squareSize,
      height: squareSize,
      child: IgnorePointer(
        child: anim.build(context, _progressFor(anim), pieceChild, animInfo),
      ),
    );
  }

  Widget _positionedPiece(
    BuildContext context,
    int id,
    String symbol,
    double squareSize,
    PieceAnimation? animation,
    PieceAnimationContext animInfo,
  ) {
    final (left, top) = _squareOffset(id, squareSize);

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

    final child = animation != null
        ? animation.build(context, _progressFor(animation), p, animInfo)
        : p;

    return Positioned(
      key: ValueKey(id),
      left: left,
      top: top,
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
      if (details.wasAccepted && !rejected) {
        afterDrag = true;
        _lastDraggedFrom = id;
      }
    });
    if (rejected) {
      widget.onDragCancelled?.call(id);
    }
    widget.onDragEnd?.call(id);
  }
}
