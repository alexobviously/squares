import 'package:squares/squares.dart';

String pieceForPlayer(String piece, Colour player) =>
    player == .white ? piece.toUpperCase() : piece.toLowerCase();

Colour playerForPiece(String piece, [Colour fallback = .white]) {
  if (piece.isEmpty) return fallback;
  final upper = piece.toUpperCase();
  final lower = piece.toLowerCase();
  if (upper == lower) return .neutralPassive;
  return piece == upper ? .white : .black;
}

String alphaLowerLabel(int index) => String.fromCharCode(asciiALower + index);
String alphaUpperLabel(int index) => String.fromCharCode(asciiAUpper + index);
String numericLabel(int index) => '${index + 1}';
