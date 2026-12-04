import 'package:bishop/bishop.dart' as bp;
import 'package:squares/squares.dart';

enum InvalidMoveBehaviour {
  ignore,
  undoAll,
  returnNull,
  throwException,
}

/// Builds a one-off [SquaresState] without having to manage a Bishop [bp.Game].
SquaresState? buildSquaresState({
  bp.Variant? variant,
  String? fen,
  bp.FenBuilder? fenBuilder,
  Colour player = .white,
  List<String> moves = const [],
  InvalidMoveBehaviour invalidMoveBehaviour = .returnNull,
  int? zobristSeed,
  int? startPosSeed,
}) {
  variant ??= .standard();
  bp.Game game = bp.Game(
    variant: variant,
    fen: fen,
    fenBuilder: fenBuilder,
    zobristSeed: zobristSeed ?? bp.Bishop.defaultSeed,
    startPosSeed: startPosSeed,
  );
  int movesMade = game.makeMultipleMoves(
    moves,
    undoOnError: invalidMoveBehaviour == .undoAll,
  );
  if (movesMade != moves.length) {
    if (invalidMoveBehaviour == .returnNull) {
      return null;
    }
    if (invalidMoveBehaviour == .throwException) {
      throw Exception('Invalid move ${moves[movesMade]}');
    }
  }
  return game.squaresState(player);
}
