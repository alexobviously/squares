import 'package:flutter/foundation.dart';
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

  /// The Bishop variant being played. Defaults to standard chess.
  BuiltVariant? variant,

  /// Widget builders for the various types of square highlights used.
  final MarkerTheme? markerTheme,

  /// Called when a legal move is made.
  final void Function(Move)? onMove,

  /// Called when the premove is changed.
  final void Function(Move?)? onSetPremove,

  /// Called when a premove is triggered after the opponent moves.
  final void Function(Move)? onPremove,

  /// How to behave on promotion moves.
  final PromotionBehaviour promotionBehaviour = .alwaysSelect,

  /// The relative hierarchy of pieces, specified by their symbols, in order
  /// from best to worst. Used in ordering the pieces in piece selectors, and
  /// in deciding which piece to auto promote to.
  /// Note that this won't change which pieces are available in selectors - that
  /// depends on the moves available - it only orders them.
  /// All symbols should be lower case.
  final List<String> pieceHierarchy = Squares.defaultPieceHierarchy,

  /// A list of Bishop moves that can be played/premoved.
  final List<Move> moves = const [],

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

  /// If true, falls back to [PieceAnimation.diff] whenever the board changes
  /// without explicit [BoardState.animations] or a last move.
  final bool animateDiff = false,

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

  /// Visual and layout configuration for promotion and gating piece selectors.
  final PieceSelectorConfig pieceSelectorConfig = .standard,

  /// Optional override for presenting piece selection UI (e.g. a modal dialog
  /// or bottom sheet). When set, [BoardController] invokes this instead of
  /// showing the in-board [PieceSelector]; call `onSelect` with the chosen
  /// index into `data.pieces`, or `null` to cancel.
  final void Function(
    PieceSelectorData data,
    void Function(int? index) onSelect,
  )?
  onRequestPieceSelection,

  /// The piece symbol currently selected in a [HandWidget] for tap-to-drop.
  /// When non-null, legal drop squares for this piece are highlighted as
  /// markers, and tapping a legal square drops the piece there.
  final String? selectedHandPiece,

  /// Called when [selectedHandPiece] should be cleared (after a drop completes,
  /// or when the user taps a non-drop square).
  final VoidCallback? onClearHandSelection,

  /// Called whenever the currently selected dense square index changes (or
  /// becomes `null` when deselected). Useful for conditional overlays such as
  /// showing a variant's promotion [RegionOverlay] only when a pawn is selected.
  final void Function(int? square)? onSelectionChanged,
}) extends StatefulWidget {
  static final BuiltVariant _defaultVariant = BuiltVariant.fromData(
    Variant.standard(),
  );

  /// The Bishop variant being played.
  final BuiltVariant variant = variant ?? _defaultVariant;

  /// Dimensions of the board, derived from [variant].
  BoardSize get size => variant.boardSize;

  late final Map<int, List<Move>> moveMap;
  late final List<Move> drops;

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
    for (Move m in moves) {
      if (m.handDrop) {
        drops.add(m);
        continue;
      }
      final from = m.denseFrom(this.variant);
      if (!moveMap.containsKey(from)) {
        moveMap[from] = [m];
      } else {
        moveMap[from]!.add(m);
      }
    }
  }

  @override
  State<BoardController> createState() => _BoardControllerState();
}

class _BoardControllerState extends State<BoardController> {
  int? selection;
  int? target;
  Move? premove;
  List<Move> dests = [];
  List<PieceSelectorData> pieceSelectors = [];

  BuiltVariant get variant => widget.variant;
  Colour get player => widget.state.playerForState(widget.playState);

  @override
  void didUpdateWidget(covariant BoardController oldWidget) {
    if (widget.selectedHandPiece != null &&
        widget.selectedHandPiece != oldWidget.selectedHandPiece) {
      selection = null;
      dests = [];
      pieceSelectors = [];
    }
    if (oldWidget.state != widget.state) {
      _onNewBoardState(oldWidget.state);
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    final premovePromo = premove?.promoSymbol(variant);
    final premoveDrop = premove?.dropSymbol(variant);
    final premoveDropSq = premove?.denseDropSquare(variant);

    final List<int> markers =
        widget.selectedHandPiece != null &&
            (widget.playState == .ourTurn || widget.playState == .theirTurn)
        ? widget.drops
              .withPieceSymbol(widget.selectedHandPiece, variant)
              .map((m) => m.denseTo(variant))
              .toList()
        : dests.map((e) => e.denseTo(variant)).toList();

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
      animateDiff: widget.animateDiff,
      animationDuration: widget.animationDuration,
      animationCurve: widget.animationCurve,
      selection: selection,
      target: target,
      pieceSelectors: pieceSelectors,
      pieceSelectorConfig: widget.pieceSelectorConfig,
      markers: markers,
      onTap: _onTap,
      acceptDrag: _acceptDrag,
      validateDrag: _validateDrag,
      onPieceSelected: _onPieceSelected,
      onDismissPieceSelector: _clearSelection,
      labelConfig: widget.labelConfig,
      backgroundConfig: widget.backgroundConfig,
      background: widget.background,
      piecePadding: widget.piecePadding,
      underlays: widget.underlays,
      overlays: [
        ...widget.overlays,
        if (premovePromo != null)
          PieceOverlay.single(
            size: widget.size,
            orientation: widget.state.orientation,
            pieceSet: widget.pieceSet,
            square: premove!.denseTo(variant),
            piece: pieceForPlayer(premovePromo, widget.state.waitingPlayer),
            opacity: widget.premovePieceOpacity,
          ),
        if (premoveDrop != null && premoveDropSq != null)
          PieceOverlay.single(
            size: widget.size,
            orientation: widget.state.orientation,
            pieceSet: widget.pieceSet,
            square: premoveDropSq,
            piece: pieceForPlayer(premoveDrop, widget.state.waitingPlayer),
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

    // If only the orientation changed while waiting on the opponent, preserve
    // any queued premove and target highlight.
    if (widget.playState == .theirTurn &&
        lastState.turn == widget.state.turn &&
        listEquals(lastState.board, widget.state.board)) {
      return;
    }

    if (premove != null &&
        widget.playState == .ourTurn &&
        widget.onPremove != null) {
      final resolved = widget.moves.resolvePremove(premove!);
      if (resolved != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => widget.onPremove!(resolved),
        );
      }
    }

    if (selection != null) {
      if (premove == null) {
        _setSelection(selection!);
      } else {
        _clearSelection();
      }
    }

    if (target != null || premove != null) {
      final hadSelection = selection != null;
      setState(() {
        premove = null;
        target = null;
        selection = null;
      });
      if (hadSelection) widget.onSelectionChanged?.call(null);
    }
  }

  void _onTap(int square) => switch (widget.playState) {
    .ourTurn => _handleMoveTap(square, _onMove),
    .theirTurn => _handleMoveTap(square, _setPremove, true),
    .observing || .finished => setState(() => selection = square),
  };

  void _onPieceSelected(PieceSelectorData data, int index) {
    if (pieceSelectors.isEmpty) return _closePieceSelectors();
    _selectPiece(data, index);
  }

  void _selectPiece(PieceSelectorData data, int index) {
    if (selection == null ||
        widget.onMove == null ||
        index < 0 ||
        index >= data.pieces.length) {
      return _closePieceSelectors();
    }
    String? piece = data.pieces[index]?.toLowerCase();
    final Move? move = widget.moves
        .fromDense(selection!, variant)
        .toDense(data.square, variant)
        .where((m) {
          if (!data.gate) return m.promoSymbol(variant) == piece;
          final gateMatches =
              !data.disambiguateGating ||
              m.denseGatingSquare(variant) == data.gatingSquare;
          return m.dropSymbol(variant) == piece && gateMatches;
        })
        .firstOrNull;
    if (move == null) {
      return _closePieceSelectors();
    }
    if (widget.playState != .theirTurn) {
      _onMove(move);
    } else {
      _setPremove(move);
    }
  }

  bool _validateDrag(PartialMove partial, int to) {
    if (partial.drop) {
      if (widget.drops.isEmpty) return false;
      return widget.drops
          .toDense(to, variant)
          .withPieceSymbol(partial.piece, variant)
          .isNotEmpty;
    }
    if (widget.moveMap[partial.from] == null) return false;
    Move? move = widget.moveMap[partial.from]!
        .where((m) => m.denseTo(variant) == to)
        .firstOrNull;
    return move != null;
  }

  void _acceptDrag(PartialMove partial, int to) {
    if (partial.drop) {
      _onDrop(partial, to);
    } else {
      _setSelection(partial.from);
      _onTap(to);
    }
  }

  void _handleMoveTap(
    int square,
    void Function(Move)? onMove, [
    bool isPremove = false,
  ]) {
    if (widget.selectedHandPiece != null) {
      final dropMoves = widget.drops
          .toDense(square, variant)
          .withPieceSymbol(widget.selectedHandPiece, variant);
      widget.onClearHandSelection?.call();
      if (dropMoves.isNotEmpty) {
        onMove?.call(dropMoves.first);
        return;
      }
      return _setSelection(square);
    }
    if (selection == null) {
      return _setSelection(square);
    }
    if (selection == square) {
      return _clearSelection();
    }
    final moves = dests.toDense(square, variant);
    if (moves.isEmpty) {
      return _setSelection(square);
    }
    List<Move> promoMoves = moves.promoMoves;
    List<Move> gatingMoves = moves.flexGatingMoves(variant);
    bool promoting = promoMoves.isNotEmpty;
    bool gating = gatingMoves.isNotEmpty;
    if (gating) {
      Set<int?> gatingSquares = {};
      for (Move m in gatingMoves) {
        gatingSquares.add(m.denseGatingSquare(variant));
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
      bool showSelector =
          widget.promotionBehaviour == .alwaysSelect ||
          (!isPremove && widget.promotionBehaviour == .autoPremove);
      if (!showSelector) {
        final m = promoMoves.bestPromo(variant, widget.pieceHierarchy);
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
    final changed = selection != square;
    setState(() {
      selection = square;
      target = null;
      dests = widget.moveMap[square] ?? [];
      pieceSelectors = [];
      premove = null;
    });
    if (changed) widget.onSelectionChanged?.call(square);
  }

  void _clearSelection() {
    final changed = selection != null;
    setState(() {
      selection = null;
      target = null;
      dests = [];
      pieceSelectors = [];
    });
    if (changed) widget.onSelectionChanged?.call(null);
  }

  void _setTarget(int square) {
    setState(() {
      target = square;
      dests = [];
    });
  }

  void _onMove(Move move) {
    widget.onMove?.call(move);
    _clearSelection();
  }

  void _setPremove(Move move) {
    premove = move;
    _setTarget(move.denseTo(variant));
    _closePieceSelectors();
    widget.onSetPremove?.call(move);
  }

  void _openPieceSelector(
    int square, {
    bool gate = false,
    int? gatingSquare,
    bool disambiguateGating = false,
  }) {
    List<Move> moves = widget.moves
        .fromDense(selection!, variant)
        .toDense(square, variant)
        .where(
          (e) => gate
              ? (e.denseGatingSquare(variant) == gatingSquare ||
                    e.denseGatingSquare(variant) == null)
              : true,
        )
        .toList();

    List<String?> pieces = moves
        .map<String?>(
          (e) => gate ? e.dropSymbol(variant) : e.promoSymbol(variant),
        )
        .toList();
    pieces.sort(_promoComp);
    if (player == .white) {
      pieces = pieces.map<String?>((e) => e?.toUpperCase()).toList();
    }

    final data = PieceSelectorData(
      square: square,
      startLight: widget.size.isLightSquare(square),
      pieces: pieces,
      gate: gate,
      gatingSquare: gatingSquare,
      disambiguateGating: disambiguateGating,
    );

    if (widget.onRequestPieceSelection != null) {
      widget.onRequestPieceSelection!(data, (index) {
        if (!mounted) return;
        if (index == null) {
          _clearSelection();
        } else {
          _selectPiece(data, index);
        }
      });
      return;
    }

    setState(() => pieceSelectors.add(data));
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
    List<Move> targetMoves = widget.drops
        .toDense(to, variant)
        .withPieceSymbol(partial.piece, variant);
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
