import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';
import 'package:squares_complex/game_controller.dart';

/// Builds variant-specific [RegionOverlay] underlays for the example app.
List<Widget> buildRegionUnderlays(
  GameState state, {
  required bool isXiangqi,
  int? selectedSquare,
}) {
  final regions = state.variant.regions;
  if (regions.isEmpty) return const [];

  return [
    if (regions['hill'] case final hill?) _hillOverlay(hill, state),
    if (!isXiangqi) ..._palaceOverlays(regions, state),
    ?_promotionOverlay(regions, state, selectedSquare),
  ];
}

RegionOverlay _hillOverlay(Region hill, GameState state) {
  final size = state.size;
  int whiteCount = 0;
  int blackCount = 0;
  for (final sq in hill.squares(size)) {
    if (!size.onBoard(sq)) continue;
    final sym = state.board.board[size.denseIndex(sq)];
    if (sym.isEmpty) continue;
    final owner = playerForPiece(sym);
    if (owner == .white) whiteCount++;
    if (owner == .black) blackCount++;
  }
  final (fill, border) = switch (whiteCount.compareTo(blackCount)) {
    > 0 => (const Color(0x33FFFFFF), const Color(0xEEFFFFFF)),
    < 0 => (const Color(0x33000000), const Color(0xEE000000)),
    _ => (const Color(0x33FFB300), const Color(0xCCFFB300)),
  };
  return RegionOverlay(
    region: hill,
    size: size,
    orientation: state.board.orientation,
    fillColor: fill,
    borderColor: border,
  );
}

List<Widget> _palaceOverlays(Map<String, Region> regions, GameState state) => [
  if (regions['redPalace'] case final red?)
    RegionOverlay(
      region: red,
      size: state.size,
      orientation: state.board.orientation,
      fillColor: const Color(0x22D32F2F),
      borderColor: const Color(0xAAD32F2F),
    ),
  if (regions['blackPalace'] case final black?)
    RegionOverlay(
      region: black,
      size: state.size,
      orientation: state.board.orientation,
      fillColor: const Color(0x221976D2),
      borderColor: const Color(0xAA1976D2),
    ),
];

RegionOverlay? _promotionOverlay(
  Map<String, Region> regions,
  GameState state,
  int? selectedSquare,
) {
  if (selectedSquare == null ||
      selectedSquare < 0 ||
      selectedSquare >= state.board.board.length) {
    return null;
  }
  final promoKey = switch (state.board.board[selectedSquare]) {
    'P' => 'wp',
    'p' => 'bp',
    _ => null,
  };
  if (promoKey == null) return null;
  final promo = regions[promoKey];
  if (promo == null) return null;
  return RegionOverlay(
    region: promo,
    size: state.size,
    orientation: state.board.orientation,
    fillColor: const Color(0x334CAF50),
    borderColor: const Color(0xCC4CAF50),
  );
}
