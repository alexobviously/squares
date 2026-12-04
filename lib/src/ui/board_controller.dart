import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

class BoardController({
  super.key,

  /// The state of the board - which pieces are on which squares, etc.
  required final BoardState state,

  /// The state of the game, from the perspective of the current player.
  required final PlayState playState,

  /// The set of widgets to use for pieces on the board.
  required final PieceSet pieceSet,

  /// Colour scheme for the board.
  final BoardTheme theme = .blueGrey,

  /// Dimensions of the board.
  final BoardSize size = .standard,

  /// Widget builders for the various types of square highlights used.
  final MarkerTheme? markerTheme,

  /// Called when a move is successfully made.
  final void Function(BoardMove)? onMove,

  /// Called when the premove is changed.
  final void Function(BoardMove?)? onSetPremove,

  /// Called when a premove is triggered.
  final void Function(BoardMove)? onPremove,

  /// How to behave on promotion moves.
  final PromotionBehaviour promotionBehaviour = .alwaysSelect,

  /// The relative hierarchy of pieces, specified by their symbols, in order
  /// from best to worst. Used in ordering the pieces in piece selectors, and
  /// in deciding which piece to auto promote to.
  /// Note that this won't change which pieces are available in selectors - that
  /// depends on the moves available - it only orders them.
  /// All symbols should be lower case.
  final List<String> pieceHierarchy = Squares.defaultPieceHierarchy,

  /// A list of moves that can be played/premoved.
  final List<BoardMove> moves = const [],

  /// Whether pieces should be draggable or not.
  final bool draggable = true,

  /// The size of pieces being dragged will be multiplied by this.
  /// 1.5 is a good value for mobile, but 1.0 is preferable for web.
  final double dragFeedbackSize = 2.0,

  /// A vector to offset the position of dragged pieces by, relative to the size of the piece.
  /// No offset is recommended for web, and Offset(0,-1) for mobile, in which case
  /// the bottom of the piece will be anchored to the finger.
  final Offset dragFeedbackOffset = const Offset(0.0, -1.0),

  /// Builds feedback for squares being hovered over by a dragged piece.
  final DragTargetFeedback? dragTargetFeedback,

  /// If true and there is a last move, it will be animated.
  final bool animatePieces = true,

  /// How long move animations take to play.
  final Duration animationDuration = Squares.defaultAnimationDuration,

  /// Animation curve for piece movements.
  /// Defaults to [Curves.easeInQuad].
  final Curve animationCurve = Squares.defaultAnimationCurve,

  /// Opacity of overlay pieces shown on the board resulting from promotion
  /// or dropping premoves.
  final double premovePieceOpacity = Squares.defaultPremovePieceOpacity,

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

  /// A list of widgets that will be inserted between the board background and
  /// the piece layer. Ensure these don't absorb any gestures to preserve board
  /// behaviour.
  final List<Widget> underlays = const [],

  /// A list of widgets that will be inserted on top of the piece layer, but
  /// below any visible piece selectors. Ensure these don't absorb any gestures
  /// to preserve board behaviour.
  final List<Widget> overlays = const [],
}) extends StatefulWidget {
  late final Map<int, List<BoardMove>> moveMap;
  late final List<BoardMove> drops;

  String get bestPiece =>
      pieceHierarchy.isNotEmpty ? pieceHierarchy.first : 'q';

  PlayerSet get dragPermissions => switch (playState) {
        .ourTurn => .fromPlayer(state.turn),
        .theirTurn => .fromPlayer(state.turn.opponent),
        .observing => .both,
        .finished => .neither,
      };

  this {
    moveMap = {};
    drops = [];
    for (BoardMove m in moves) {
      if (m.handDrop) {
        drops.add(m);
        continue;
      }
      if (!moveMap.containsKey(m.from)) {
        moveMap[m.from] = [m];
      } else {
        moveMap[m.from]!.add(m);
      }
    }
  }

  @override
  State<BoardController> createState() => _BoardControllerState();
}

class _BoardControllerState extends State<BoardController> {
  int? selection;
  int? target;
  BoardMove? premove;
  List<BoardMove> dests = [];
  List<PieceSelectorData> pieceSelectors = [];

  Colour get player => widget.state.playerForState(widget.playState);

  @override
  void didUpdateWidget(covariant BoardController oldWidget) {
    if (oldWidget.state != widget.state) {
      _onNewBoardState(oldWidget.state);
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    return BoardWidget(
      state: widget.state,
      playState: widget.playState,
      pieceSet: widget.pieceSet,
      theme: widget.theme,
      size: widget.size,
      markerTheme: widget.markerTheme ?? .basic,
      draggable: widget.draggable,
      dragFeedbackSize: widget.dragFeedbackSize,
      dragFeedbackOffset: widget.dragFeedbackOffset,
      dragPermissions: widget.dragPermissions,
      dragTargetFeedback: widget.dragTargetFeedback,
      animatePieces: widget.animatePieces,
      animationDuration: widget.animationDuration,
      animationCurve: widget.animationCurve,
      selection: selection,
      target: target,
      pieceSelectors: pieceSelectors,
      markers: dests.map((e) => e.to).toList(),
      onTap: _onTap,
      acceptDrag: _acceptDrag,
      validateDrag: _validateDrag,
      onPieceSelected: _onPieceSelected,
      labelConfig: widget.labelConfig,
      backgroundConfig: widget.backgroundConfig,
      background: widget.background,
      piecePadding: widget.piecePadding,
      underlays: widget.underlays,
      overlays: [
        ...widget.overlays,
        if (premove?.promotion ?? false)
          PieceOverlay.single(
            size: widget.size,
            orientation: widget.state.orientation,
            pieceSet: widget.pieceSet,
            square: premove!.to,
            piece: pieceForPlayer(premove!.promo!, widget.state.waitingPlayer),
            opacity: widget.premovePieceOpacity,
          ),
        if (premove?.drop ?? false)
          PieceOverlay.single(
            size: widget.size,
            orientation: widget.state.orientation,
            pieceSet: widget.pieceSet,
            square: premove!.dropSquare!,
            piece: pieceForPlayer(premove!.piece!, widget.state.waitingPlayer),
            opacity: widget.premovePieceOpacity,
          ),
      ],
    );
  }

  void _onNewBoardState(BoardState lastState) {
    if (widget.state.orientation != lastState.orientation) {
      // detect if the board has flipped
      _closePieceSelectors();
    }

    if (premove != null && widget.onPremove != null) {
      final premove = this.premove!;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => widget.onPremove!(premove));
    }

    if (selection != null) {
      if (premove == null) {
        _setSelection(selection!);
      } else {
        _clearSelection();
      }
    }

    if (target != null) {
      setState(() {
        premove = null;
        target = null;
        selection = null;
      });
    }
  }

  void _onTap(int square) => switch (widget.playState) {
        .ourTurn => _handleMoveTap(square, _onMove),
        .theirTurn => _handleMoveTap(square, _setPremove, true),
        .observing || .finished => setState(() => selection = square),
      };

  void _onPieceSelected(PieceSelectorData data, int index) {
    if (pieceSelectors.isEmpty || selection == null || widget.onMove == null) {
      return _closePieceSelectors();
    }
    String? piece = data.pieces[index]?.toLowerCase();
    final BoardMove fallback = !data.gate
        ? BoardMove(
            from: selection!,
            to: data.square,
            promo: piece,
          )
        : BoardMove(
            from: selection!,
            to: data.square,
            piece: piece,
            gatingSquare: data.disambiguateGating ? data.gatingSquare : null,
          );
    final BoardMove move = widget.moves
            .from(selection!)
            .to(data.square)
            .where((m) {
              if (!data.gate) return m.promo?.toLowerCase() == piece;
              final gateMatches = !data.disambiguateGating ||
                  m.gatingSquare == data.gatingSquare;
              return m.piece?.toLowerCase() == piece && gateMatches;
            })
            .firstOrNull ??
        fallback;
    if (widget.playState != .theirTurn) {
      if (widget.onMove != null) _onMove(move);
    } else {
      _setPremove(move);
    }
  }

  bool _validateDrag(PartialMove partial, int to) {
    if (partial.drop) {
      if (widget.drops.isEmpty) return false;
      return widget.drops.to(to).withPiece(partial.piece).isNotEmpty;
    }
    if (widget.moveMap[partial.from] == null) return false;
    BoardMove? move = widget.moveMap[partial.from]!
        .where((m) => m.to == to)
        .firstOrNull;
    return move != null;
  }

  void _acceptDrag(PartialMove partial, int to) {
    if (partial.drop) {
      _onDrop(partial, to);
    } else {
      _setSelection(partial.from);
      // afterDrag = true;
      _onTap(to);
    }
  }

  void _handleMoveTap(
    int square,
    void Function(BoardMove)? onMove, [
    bool isPremove = false,
  ]) {
    if (selection == null) {
      return _setSelection(square);
    }
    if (selection == square) {
      return _clearSelection();
    }
    final moves = dests.to(square);
    if (moves.isEmpty) {
      return _setSelection(square);
    }
    List<BoardMove> promoMoves = moves.promoMoves;
    List<BoardMove> gatingMoves = moves.gatingMoves;
    bool promoting = promoMoves.isNotEmpty;
    bool gating = gatingMoves.isNotEmpty;
    if (gating) {
      Set<int?> gatingSquares = {};
      for (BoardMove m in gatingMoves) {
        gatingSquares.add(m.gatingSquare);
      }
      for (int? x in gatingSquares) {
        _openPieceSelector(
          square,
          gate: true,
          gatingSquare: x,
          disambiguateGating: gatingSquares.length > 1,
        );
      }
    } else if (promoting) {
      bool showSelector = widget.promotionBehaviour == .alwaysSelect ||
          (!isPremove && widget.promotionBehaviour == .autoPremove);
      if (!showSelector) {
        final m = promoMoves.bestPromo(widget.pieceHierarchy);
        if (m != null) {
          return onMove?.call(m);
        }
      }
      _openPieceSelector(square);
    } else {
      onMove?.call(moves.first);
    }
  }

  void _setSelection(int square) {
    setState(() {
      selection = square;
      target = null;
      dests = widget.moveMap[square] ?? [];
      pieceSelectors = [];
      premove = null;
    });
  }

  void _clearSelection() {
    setState(() {
      selection = null;
      target = null;
      dests = [];
      pieceSelectors = [];
    });
  }

  void _setTarget(int square) {
    setState(() {
      target = square;
      dests = [];
    });
  }

  void _onMove(BoardMove move) {
    widget.onMove?.call(move);
    _clearSelection();
  }

  void _setPremove(BoardMove move) {
    premove = move;
    _setTarget(move.to);
    _closePieceSelectors();
    widget.onSetPremove?.call(move);
  }

  void _openPieceSelector(
    int square, {
    bool gate = false,
    int? gatingSquare,
    bool disambiguateGating = false,
  }) {
    List<BoardMove> moves = widget.moves
        .from(selection!)
        .to(square)
        .where(
          (e) => gate
              ? (e.gatingSquare == gatingSquare || e.gatingSquare == null)
              : true,
        )
        .toList();

    List<String?> pieces =
        moves.map<String?>((e) => gate ? e.piece : e.promo).toList();
    pieces.sort(_promoComp);
    if (player == .white) {
      pieces = pieces.map<String?>((e) => e?.toUpperCase()).toList();
    }

    setState(() {
      pieceSelectors.add(
        PieceSelectorData(
          square: square,
          startLight: widget.size.isLightSquare(square),
          pieces: pieces,
          gate: gate,
          gatingSquare: gatingSquare,
          disambiguateGating: disambiguateGating,
        ),
      );
    });
  }

  void _closePieceSelectors() {
    setState(() => pieceSelectors = []);
  }

  int _promoComp(String? a, String? b) {
    if (a == null) return -1;
    if (b == null) return 1;
    return widget.pieceHierarchy
        .indexOf(a)
        .compareTo(widget.pieceHierarchy.indexOf(b));
  }

  void _onDrop(PartialMove partial, int to) {
    List<BoardMove> targetMoves = widget.drops.to(to).withPiece(partial.piece);
    if (targetMoves.isEmpty) {
      _clearSelection();
    } else {
      switch (widget.playState) {
        case .ourTurn:
          _onMove(targetMoves.first);
        case .theirTurn:
          _setPremove(targetMoves.first);
        case .observing || .finished:
          break;
      }
    }
  }
}
