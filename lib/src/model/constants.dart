import 'package:bishop/bishop.dart';
import 'package:flutter/widgets.dart';

const int asciiALower = 97;
const int asciiAUpper = 65;

class Squares {
  static const Colour white = .white;
  static const Colour black = .black;
  static const int invalid = -1;
  static const int hand = -2;
  static const List<String> standardPieces = ['Q', 'R', 'B', 'N', 'P'];
  static const List<String> defaultPieceHierarchy = [
    'd',
    'q',
    'a',
    'c',
    'r',
    'b',
    'n',
    'p',
  ];

  static const defaultAnimationDuration = Duration(milliseconds: 250);
  static const defaultAnimationCurve = Curves.easeInQuad;
  static const defaultPremovePieceOpacity = 0.75;

  static Widget get xiangqiBackground =>
      Image.asset('lib/backgrounds/xiangqi.png', package: 'squares');
}
