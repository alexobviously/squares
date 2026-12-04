import 'package:bishop/bishop.dart' as bishop;
import 'package:squares/squares.dart';

class const GameConfig({
  required final bishop.Variant variant,
  final Colour humanPlayer = .white,
  final OpponentType opponentType = .ai,
  final String? fen,
});

enum const OpponentType(final String title) {
  randomMover('Random Mover'),
  ai('AI'),
  human('Human');
}
