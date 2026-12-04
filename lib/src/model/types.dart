import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// A function that returns an `int`.
typedef IntCallback = int Function();

/// A function that builds a widget, given a [context], [size] and [colour].
typedef MarkerBuilder = Widget Function(
  BuildContext context,
  double size,
  Color colour,
);

/// Data representation of a marker on the board, to simplify building them.
class Marker {
  /// The colour of the marker.
  final HighlightType colour;

  /// Whether the marker is for a square that has a piece on it or not.
  final bool hasPiece;

  const Marker({
    required this.colour,
    required this.hasPiece,
  });
  factory Marker.empty(HighlightType colour) =>
      Marker(colour: colour, hasPiece: false);
  factory Marker.piece(HighlightType colour) =>
      Marker(colour: colour, hasPiece: true);
}

/// Various types of highlights that might be present on the board.
enum HighlightType {
  check,
  checkmate,
  previous,
  selected,
  premove,
}

/// The core state of play, from a player's perpective.
enum PlayState {
  observing,
  ourTurn,
  theirTurn,
  finished;

  bool get playing => this == ourTurn || this == theirTurn;
}

/// A configuration for a piece selector, i.e. for promotion or gating.
class PieceSelectorData {
  /// The square that the move that spawned this selector is *to*.
  /// For promotion and some types of gating, this will also serve as the square
  /// that the selector is anchored to.
  final int square;

  /// A piece selector has alternating colour background squares like a board.
  /// [startLight] indicates whether the first square should be light.
  final bool startLight;

  /// The pieces in the selector. Null indicates an empty square and can be used
  /// a move could have a selected piece or not, such as with Crazyhouse drops.
  final List<String?> pieces;

  /// Whether this is a gating selector, or a promotion selector.
  final bool gate;

  /// The square to anchor the selector to if gating. If this is null, then
  /// [square] will be used instead.
  final int? gatingSquare;

  /// Used during algebraic move string generation as a result of moves made
  /// by a piece selector. There are cases where multiple piece selectors can
  /// be shown at once for gating, such as when a castling move is made.
  /// If there is only one then we don't want to disambiguate. Remember that
  /// the piece selector (or indeed a `BoardController`) has no knowledge
  /// of castling.
  final bool disambiguateGating;

  PieceSelectorData({
    required this.square,
    required this.startLight,
    required this.pieces,
    this.gate = false,
    this.gatingSquare,
    this.disambiguateGating = false,
  });

  @override
  String toString() => 'PieceSelectorData($square, $pieces, gate: $gate)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PieceSelectorData &&
          square == other.square &&
          startLight == other.startLight &&
          gate == other.gate &&
          gatingSquare == other.gatingSquare &&
          disambiguateGating == other.disambiguateGating &&
          listEquals(pieces, other.pieces);

  @override
  int get hashCode => Object.hash(
        square,
        startLight,
        Object.hashAll(pieces),
        gate,
        gatingSquare,
        disambiguateGating,
      );
}

/// Behaviour to use on promotion, regarding showing the piece selector.
/// * alwaysSelect: always show the piece selector.
/// * autoPremove: don't show the piece selector for premoves, pick the best piece.
/// * alwaysAuto: never show the piece selector, pick the best piece.
enum PromotionBehaviour {
  /// Always show the piece selector.
  alwaysSelect,

  /// Don't show the piece selector for premoves, pick the best piece.
  autoPremove,

  /// Never show the piece selector, pick the best piece.
  alwaysAuto,
}

enum FileLabelPosition {
  top,
  bottom,
}

enum RankLabelPosition {
  left,
  right,
}

typedef Labeller = String Function(int);

/// Configuration for `LabelOverlay`.
class LabelConfig {
  /// Whether labels should be shown at all.
  final bool showLabels;

  /// The scale of labels relative to the size of the square, where 1.0 is the
  /// full width/height of the square.
  final double labelScale;

  /// The position of the file labels (top or bottom).
  final FileLabelPosition fileLabelPosition;

  /// The position of the rank labels (left or right).
  final RankLabelPosition rankLabelPosition;

  /// Defines how file label strings are built from indices.
  final Labeller fileLabeller;

  /// Defines how rank label strings are built from indices.
  final Labeller rankLabeller;

  /// Text style of the labels.
  /// Will have a colour applied to it depending on the square.
  final TextStyle textStyle;

  const LabelConfig({
    this.showLabels = true,
    this.labelScale = 0.25,
    this.fileLabelPosition = FileLabelPosition.bottom,
    this.rankLabelPosition = RankLabelPosition.right,
    this.fileLabeller = alphaLowerLabel,
    this.rankLabeller = numericLabel,
    this.textStyle = const TextStyle(height: 1.0, fontWeight: FontWeight.bold),
  });

  /// The standard labelling configuration.
  static const standard = LabelConfig(showLabels: true);

  /// Disabled labels.
  static const disabled = LabelConfig(showLabels: false);
}

/// Configuration for `BoardBackground`.
class BackgroundConfig {
  /// Whether to draw normal squares, i.e. squares that are not highlighted.
  final bool drawNormalSquares;

  /// Whether to draw squares that are highlighted.
  final bool drawHighlightedSquares;

  /// Whether to draw markers.
  final bool drawMarkers;

  /// Opacity modifier for drawn squares.
  final double? opacity;

  /// Whether to modify the opacity of squares that already have a translucent
  /// (i.e., not 1.0) opacity.
  final bool modifyTranslucentOpacity;

  /// A `BoxDecoration` that will be applied to the main Container for each
  /// square. You can use this to change its shape, e.g. to make it a circle.
  final BoxDecoration squareDecoration;

  const BackgroundConfig({
    this.drawNormalSquares = true,
    this.drawHighlightedSquares = true,
    this.drawMarkers = true,
    this.opacity,
    this.modifyTranslucentOpacity = false,
    this.squareDecoration = const BoxDecoration(),
  });
  static const standard = BackgroundConfig();
  static const noBackground =
      BackgroundConfig(drawNormalSquares: false, opacity: 0.5);
  static const xiangqi = BackgroundConfig(
    drawNormalSquares: false,
    opacity: 0.5,
    squareDecoration: BoxDecoration(shape: BoxShape.circle),
  );
}

/// Just a convenience class for configuring things that could apply to one
/// player, neither or both.
class PlayerSet {
  final bool white;
  final bool black;
  bool forPlayer(int player) =>
      {Squares.white: white, Squares.black: black}[player] ?? false;
  const PlayerSet(this.white, this.black);
  static const onlyWhite = PlayerSet(true, false);
  static const onlyBlack = PlayerSet(false, true);
  static const neither = PlayerSet(false, false);
  static const both = PlayerSet(true, true);
  factory PlayerSet.fromPlayer(int player) =>
      {Squares.white: onlyWhite, Squares.black: onlyBlack}[player] ?? neither;
}
