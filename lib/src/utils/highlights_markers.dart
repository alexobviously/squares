import 'package:squares/squares.dart';

Map<int, Marker> generateMarkers({
  HighlightType colour = .selected,
  required BoardState state,
  required List<int> squares,
}) {
  return Map<int, Marker>.fromEntries(
    squares.map(
      (e) => MapEntry<int, Marker>(
        e,
        Marker(
          colour: colour,
          hasPiece: state.board[e].isNotEmpty,
        ),
      ),
    ),
  );
}

Map<int, HighlightType> generateHighlights({
  int? selection,
  int? target,
  required BoardState state,
  PlayState playState = .observing,
}) {
  HighlightType selectionColour = playState != .theirTurn
      ? .selected
      : .premove;
  Map<int, HighlightType> highlights = {
    ?selection: selectionColour,
    ?target: selectionColour,
    if (state.lastFrom != null &&
        state.lastFrom != selection &&
        state.lastFrom != target)
      state.lastFrom!: .previous,
    if (state.lastTo != null &&
        state.lastTo != selection &&
        state.lastTo != target)
      state.lastTo!: .previous,
    if (state.checkSquare != null &&
        state.checkSquare != selection &&
        state.checkSquare != target)
      state.checkSquare!: playState == .finished ? .checkmate : .check,
  };
  return highlights;
}
