import 'package:squares/squares.dart';

String pieceForPlayer(String piece, Colour player) =>
    player == .white ? piece.toUpperCase() : piece.toLowerCase();

Colour playerForPiece(String piece, [Colour fallback = .white]) =>
    piece.isEmpty
        ? fallback
        : piece == piece.toUpperCase()
            ? .white
            : .black;

String alphaLowerLabel(int index) => String.fromCharCode(asciiALower + index);
String alphaUpperLabel(int index) => String.fromCharCode(asciiAUpper + index);
String numericLabel(int index) => '${index + 1}';
