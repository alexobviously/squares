part of 'board.dart';

/// The target layer of a board.
/// Uses a single board-level [DragTarget] and [Listener] to map pointer
/// coordinates to dense squares in O(1), replacing per-square targets.
class const BoardTargets({
  super.key,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Determines which way around the board is facing.
  /// [Colour.white] will place the white pieces at the bottom,
  /// and [Colour.black] will place the black pieces there.
  final Colour orientation = .white,

  /// Called when a square is tapped (on primary pointer down).
  final void Function(int)? onTap,

  /// Called when a piece moves over a new square. This includes external pieces,
  /// such as those that came from hands or another board.
  final bool Function(PartialMove, int)? validateDrag,

  /// Called when a square accepts a piece dragged onto it.
  final void Function(PartialMove, int)? acceptDrag,

  /// Called when a draggable leaves a square.
  final void Function(PartialMove, int)? onDragLeave,

  /// Builds feedback for squares being hovered over by a dragged piece.
  final DragTargetFeedback? feedback,
}) extends StatefulWidget {
  @override
  State<BoardTargets> createState() => _BoardTargetsState();
}

class _BoardTargetsState extends State<BoardTargets> {
  int? _hoverSquare;
  PartialMove? _hoverMove;
  bool _hoverValid = false;

  int? _squareAt(Offset localPos, double squareSize) {
    if (squareSize <= 0) return null;
    final file = (localPos.dx / squareSize).floor();
    final rank = (localPos.dy / squareSize).floor();
    if (file < 0 ||
        file >= widget.size.h ||
        rank < 0 ||
        rank >= widget.size.v) {
      return null;
    }
    return widget.size.denseSquare(rank, file, widget.orientation);
  }

  int? _squareFromGlobal(
    BuildContext context,
    Offset globalPos,
    double squareSize,
  ) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return _squareAt(box.globalToLocal(globalPos), squareSize);
  }

  void _updateHover(PartialMove move, int? sq) {
    if (sq == _hoverSquare && move == _hoverMove) return;
    if (_hoverSquare != null && _hoverMove != null && sq != _hoverSquare) {
      widget.onDragLeave?.call(_hoverMove!, _hoverSquare!);
    }
    final valid = sq != null && (widget.validateDrag?.call(move, sq) ?? false);
    setState(() {
      _hoverSquare = sq;
      _hoverMove = sq != null ? move : null;
      _hoverValid = valid;
    });
  }

  void _clearHover([PartialMove? leaving]) {
    if (_hoverSquare != null) {
      final move = leaving ?? _hoverMove;
      if (move != null) {
        widget.onDragLeave?.call(move, _hoverSquare!);
      }
      setState(() {
        _hoverSquare = null;
        _hoverMove = null;
        _hoverValid = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BoardLayoutBuilder(
      size: widget.size,
      builder: (context, squareSize) {
        final boardWidth = squareSize * widget.size.h;
        final boardHeight = squareSize * widget.size.v;
        final dragTarget = DragTarget<PartialMove>(
          hitTestBehavior: .translucent,
          onWillAcceptWithDetails: (details) {
            final sq = _squareFromGlobal(context, details.offset, squareSize);
            _updateHover(details.data, sq);
            return true;
          },
          onMove: (details) {
            final sq = _squareFromGlobal(context, details.offset, squareSize);
            _updateHover(details.data, sq);
          },
          onAcceptWithDetails: (details) {
            final sq = _squareFromGlobal(context, details.offset, squareSize);
            final move = details.data;
            final valid =
                sq != null && (widget.validateDrag?.call(move, sq) ?? false);
            _BoardDragScope.maybeOf(context)?.lastDropRejected = !valid;
            _clearHover();
            if (valid) {
              widget.acceptDrag?.call(move, sq);
            }
          },
          onLeave: _clearHover,
          builder: (context, _, _) {
            Widget? feedbackWidget;
            if (widget.feedback != null &&
                _hoverSquare != null &&
                _hoverMove != null) {
              feedbackWidget = widget.feedback!.build(
                context: context,
                id: _hoverSquare!,
                squareSize: squareSize,
                accepted: _hoverValid ? [_hoverMove] : const [],
                rejected: _hoverValid ? const [] : [_hoverMove],
              );
            }

            Widget content = const SizedBox.expand();
            if (feedbackWidget != null && _hoverSquare != null) {
              int rank = _hoverSquare! ~/ widget.size.h;
              int file = _hoverSquare! % widget.size.h;
              if (widget.orientation == .black) {
                rank = widget.size.v - rank - 1;
                file = widget.size.h - file - 1;
              }
              content = Stack(
                children: [
                  Positioned(
                    left: file * squareSize,
                    top: rank * squareSize,
                    width: squareSize,
                    height: squareSize,
                    child: IgnorePointer(child: feedbackWidget),
                  ),
                ],
              );
            }

            return content;
          },
        );
        return SizedBox(
          width: boardWidth,
          height: boardHeight,
          child: widget.onTap == null
              ? dragTarget
              : Listener(
                  behavior: .opaque,
                  onPointerDown: (event) {
                    if (event.kind == .mouse &&
                        event.buttons != kPrimaryMouseButton) {
                      return;
                    }
                    final sq = _squareAt(event.localPosition, squareSize);
                    if (sq != null) widget.onTap!(sq);
                  },
                  child: dragTarget,
                ),
        );
      },
    );
  }
}
