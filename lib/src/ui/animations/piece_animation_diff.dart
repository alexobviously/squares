part of 'piece_animation.dart';

List<PieceAnimation> _diffBoardAnimations(
  List<String> from,
  List<String> to, {
  BoardSize size = .standard,
  SlideAnimationFactory? onSlide,
  SquareAnimationFactory? onAppear,
  SquareAnimationFactory? onRemove,
}) {
  final len = math.min(from.length, to.length);
  final vanished = <String, List<int>>{};
  final appeared = <String, List<int>>{};

  for (int sq = 0; sq < len; sq++) {
    final a = from[sq];
    final b = to[sq];
    if (a == b) continue;
    if (a.isNotEmpty) (vanished[a] ??= []).add(sq);
    if (b.isNotEmpty) (appeared[b] ??= []).add(sq);
  }

  final animations = <PieceAnimation>[];
  final symbols = {...vanished.keys, ...appeared.keys};

  for (final sym in symbols) {
    final fromSquares = [...?vanished[sym]];
    final toSquares = [...?appeared[sym]];

    // Greedily pair closest (fromSq, toSq) squares for the same piece symbol.
    while (fromSquares.isNotEmpty && toSquares.isNotEmpty) {
      int bestFromIdx = 0;
      int bestToIdx = 0;
      int bestDistSq = 1 << 30;
      for (int i = 0; i < fromSquares.length; i++) {
        for (int j = 0; j < toSquares.length; j++) {
          final dr = size.rankDiff(fromSquares[i], toSquares[j]);
          final df = size.fileDiff(fromSquares[i], toSquares[j]);
          final distSq = dr * dr + df * df;
          if (distSq < bestDistSq) {
            bestDistSq = distSq;
            bestFromIdx = i;
            bestToIdx = j;
          }
        }
      }
      final fromSq = fromSquares.removeAt(bestFromIdx);
      final toSq = toSquares.removeAt(bestToIdx);
      animations.add(
        onSlide?.call(fromSq, toSq, sym) ??
            SlideAnimation(from: fromSq, to: toSq),
      );
    }

    for (final sq in fromSquares) {
      animations.add(
        onRemove?.call(sq, sym) ?? FadeOutAnimation(square: sq, piece: sym),
      );
    }
    for (final sq in toSquares) {
      animations.add(
        onAppear?.call(sq, sym) ?? DropAnimation(square: sq),
      );
    }
  }

  return animations;
}
