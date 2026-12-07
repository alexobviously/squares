import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// How a [PositionedPieceSelector] is anchored relative to the board.
enum PieceSelectorAnchor {
  /// Anchored on the promotion or gating square, clamped to the board edges.
  square,

  /// Centred over the board.
  center,
}

/// Custom builder for an individual piece tile inside [PieceSelector].
typedef PieceSelectorTileBuilder = Widget Function(
  BuildContext context,
  int index,
  Widget piece,
  double tileSize,
  VoidCallback onTap,
);

/// Custom builder for the entire [PieceSelector] popup body.
typedef PieceSelectorBuilder = Widget Function(
  BuildContext context,
  PieceSelectorData data,
  List<Widget> pieces,
  double squareSize,
  void Function(int index) onSelect,
);

/// Visual and layout configuration for [PieceSelector] and
/// [PositionedPieceSelector].
class const PieceSelectorConfig({
  /// Layout direction for the built-in piece selector.
  final Axis direction = .vertical,

  /// Where the selector is anchored relative to the board.
  final PieceSelectorAnchor anchor = .square,

  /// Tile size relative to the board's `squareSize`.
  final double pieceSizeFactor = 1.0,

  /// Spacing between piece tiles in the built-in layout.
  final double spacing = 0.0,

  /// Padding inside the selector container.
  final EdgeInsets padding = .zero,

  /// Optional decoration for the outer selector container (e.g. rounded card,
  /// border, drop shadow, or background colour).
  final BoxDecoration? decoration,

  /// Optional decoration for each piece tile, overriding the default
  /// alternating light/dark board square background.
  final BoxDecoration? tileDecoration,

  /// Whether to render `markerTheme.piece` behind each piece in the default
  /// tile.
  final bool showMarker = true,

  /// Optional scrim colour painted behind the selector over the board.
  final Color? scrimColor,

  /// Whether tapping outside the selector dismisses it without forwarding the
  /// tap to the board underneath.
  final bool dismissOnScrimTap = true,

  /// Optional custom tile builder. Keeps the built-in layout, anchoring,
  /// clamping, and scrim handling while letting you style each tile.
  final PieceSelectorTileBuilder? tileBuilder,

  /// Optional full selector builder. Keeps anchoring, clamping, and scrim
  /// handling while letting you build the entire selector widget from [pieces].
  final PieceSelectorBuilder? builder,
}) {
  static const PieceSelectorConfig standard = PieceSelectorConfig();

  /// A clean horizontal card centred over the board with a subtle scrim.
  static const PieceSelectorConfig centeredCard = PieceSelectorConfig(
    direction: .horizontal,
    anchor: .center,
    spacing: 4.0,
    padding: EdgeInsets.all(6.0),
    showMarker: false,
    scrimColor: Color(0x55000000),
    decoration: BoxDecoration(
      color: Color(0xFFF5F5F5),
      borderRadius: BorderRadius.all(Radius.circular(10)),
      boxShadow: [
        BoxShadow(
          color: Color(0x44000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
  );
}

/// A popup widget used to select pieces to be used for promotion, or for gating.
class const PieceSelector({
  super.key,

  /// Data object holding the configuration for the selector.
  required final PieceSelectorData data,

  /// The theme to use for the 'squares' behind the pieces.
  required final BoardTheme theme,

  /// Widget builders for the various types of square markers used.
  final MarkerTheme markerTheme = .basic,

  /// The set of widgets to use for the pieces.
  required final PieceSet pieceSet,

  /// The size (width/height) of one square.
  required final double squareSize,

  /// Visual and layout configuration for the selector.
  final PieceSelectorConfig config = .standard,

  /// Called when a piece is tapped.
  final void Function(int)? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pieces = [
      for (final p in data.pieces)
        p == null ? const SizedBox.shrink() : pieceSet.piece(context, p),
    ];

    if (config.builder != null) {
      return config.builder!(
        context,
        data,
        pieces,
        squareSize,
        (i) => onTap?.call(i),
      );
    }

    final tileSize = squareSize * config.pieceSizeFactor;
    final children = <Widget>[];
    for (int i = 0; i < pieces.length; i++) {
      if (i > 0 && config.spacing > 0) {
        children.add(
          config.direction == .vertical
              ? SizedBox(height: config.spacing)
              : SizedBox(width: config.spacing),
        );
      }
      children.add(_buildTile(context, i, pieces[i], tileSize));
    }

    Widget body = Flex(
      direction: config.direction,
      mainAxisSize: .min,
      children: children,
    );

    if (config.padding != .zero || config.decoration != null) {
      body = Container(
        padding: config.padding,
        decoration: config.decoration,
        child: body,
      );
    }

    return body;
  }

  Widget _buildTile(
    BuildContext context,
    int index,
    Widget piece,
    double tileSize,
  ) {
    void handleTap() => onTap?.call(index);

    if (config.tileBuilder != null) {
      return config.tileBuilder!(context, index, piece, tileSize, handleTap);
    }

    final BoxDecoration decoration =
        config.tileDecoration ??
        (config.decoration != null
            ? const BoxDecoration()
            : BoxDecoration(
                color: index % 2 == (data.startLight ? 0 : 1)
                    ? theme.lightSquare
                    : theme.darkSquare,
              ));

    return GestureDetector(
      onTap: handleTap,
      child: Container(
        width: tileSize,
        height: tileSize,
        decoration: decoration,
        child: Stack(
          children: [
            if (config.showMarker)
              markerTheme.piece(context, tileSize, theme.selected),
            SizedBox(
              width: tileSize,
              height: tileSize,
              child: FittedBox(child: piece),
            ),
          ],
        ),
      ),
    );
  }
}

/// A piece selector, positioned relative to a board presumably behind it.
class const PositionedPieceSelector({
  super.key,

  /// Data object holding the configuration for the selector.
  required final PieceSelectorData data,

  /// The current state of the board behind this piece selector.
  required final BoardState boardState,

  /// The size of the board behind this piece selector.
  required final BoardSize boardSize,

  /// The theme to use for the 'squares' behind the pieces.
  required final BoardTheme theme,

  /// Widget builders for the various types of square markers used.
  final MarkerTheme markerTheme = .basic,

  /// The set of widgets to use for the pieces.
  required final PieceSet pieceSet,

  /// The size (width/height) of one square.
  required final double squareSize,

  /// Visual and layout configuration for the selector.
  final PieceSelectorConfig config = .standard,

  /// Called when a piece is tapped.
  final void Function(int)? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selector = PieceSelector(
      data: data,
      theme: theme,
      markerTheme: markerTheme,
      pieceSet: pieceSet,
      squareSize: squareSize,
      config: config,
      onTap: onTap,
    );

    if (config.anchor == .center) {
      return Positioned.fill(
        child: Center(child: selector),
      );
    }

    final square = data.gate ? (data.gatingSquare ?? data.square) : data.square;
    int rank = boardSize.denseRank(square) - 1;
    int file = boardSize.denseFile(square);
    final bool flip =
        (data.gate && boardState.orientation == boardState.turn) ||
        ((boardState.orientation == .white && rank == 0) ||
            (boardState.orientation == .black && rank == boardSize.maxRank));
    if (boardState.orientation == .white) {
      rank = boardSize.v - rank - 1;
    }
    if (boardState.orientation == .black) {
      file = boardSize.h - file - 1;
    }
    if (flip && config.direction == .vertical) {
      rank = rank - data.pieces.length + 1;
    }

    final boardWidth = squareSize * boardSize.h;
    final boardHeight = squareSize * boardSize.v;
    final tileSize = squareSize * config.pieceSizeFactor;
    final n = data.pieces.length;
    final mainExtent = n * tileSize + (n > 1 ? (n - 1) * config.spacing : 0.0);
    final estWidth =
        (config.direction == .horizontal ? mainExtent : tileSize) +
        config.padding.horizontal;
    final estHeight =
        (config.direction == .vertical ? mainExtent : tileSize) +
        config.padding.vertical;

    final maxX = math.max(0.0, boardWidth - estWidth);
    final maxY = math.max(0.0, boardHeight - estHeight);
    final x = (squareSize * file).clamp(0.0, maxX);
    final y = (squareSize * rank).clamp(0.0, maxY);

    return Positioned(
      left: x,
      top: y,
      child: selector,
    );
  }
}
