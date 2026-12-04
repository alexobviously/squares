import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squares/squares.dart';

void main() {
  group('SquaresBoardSizeExtension', () {
    test('maps display rank/file to dense indices for both orientations', () {
      const size = BoardSize.standard;
      // Top-left for white is a8 (0); bottom-right is h1 (63).
      expect(size.denseSquare(0, 0, .white), 0);
      expect(size.denseSquare(7, 7, .white), 63);
      // Flipped for black: top-left is h1 (63); bottom-right is a8 (0).
      expect(size.denseSquare(0, 0, .black), 63);
      expect(size.denseSquare(7, 7, .black), 0);
    });

    test('round-trips dense square names on non-square boards', () {
      const xiangqi = BoardSize.xiangqi; // 9x10
      for (int sq = 0; sq < xiangqi.numSquares; sq++) {
        final name = xiangqi.denseSquareName(sq);
        expect(xiangqi.denseSquareNumber(name), sq);
      }
      expect(xiangqi.denseSquareNumber('hand'), Squares.hand);
      expect(xiangqi.denseSquareName(0), 'a10');
      expect(xiangqi.denseSquareName(xiangqi.numSquares - 1), 'i1');
    });

    test('computes square colours and diffs', () {
      const size = BoardSize.standard;
      // a8 (0) is light, h8 (7) is dark, a1 (56) is dark, h1 (63) is light.
      expect(size.isLightSquare(0), isTrue);
      expect(size.isDarkSquare(7), isTrue);
      expect(size.isDarkSquare(56), isTrue);
      expect(size.isLightSquare(63), isTrue);

      final e2 = size.denseSquareNumber('e2');
      final e4 = size.denseSquareNumber('e4');
      final c3 = size.denseSquareNumber('c3');
      expect(size.rankDiff(e2, e4), 2);
      expect(size.fileDiff(e2, e4), 0);
      expect(size.fileDiff(e2, c3), -2);
      expect(size.rankDiff(e2, c3), 1);
    });
  });

  group('BoardState', () {
    test('generates FEN for standard and non-square boards', () {
      const size = BoardSize(4, 3);
      const state = BoardState(
        board: [
          'k',
          '',
          '',
          'r',
          '',
          '',
          '',
          '',
          'R',
          '',
          'P',
          'K',
        ],
      );
      expect(state.fen(size), 'k2r/4/R1PK');
    });

    test('copyWith clears nullable highlights when requested', () {
      const state = BoardState(
        board: ['K', '', '', 'k'],
        lastFrom: 0,
        lastTo: 1,
        checkSquare: 3,
      );
      final cleared = state.copyWith(clearLastMove: true, clearCheck: true);
      expect(cleared.lastFrom, isNull);
      expect(cleared.lastTo, isNull);
      expect(cleared.checkSquare, isNull);
      expect(cleared.board, state.board);
    });

    test('value equality compares board contents deeply', () {
      final a = BoardState(board: List.of(['K', '', 'k', '']), turn: .white);
      final b = BoardState(board: List.of(['K', '', 'k', '']), turn: .white);
      final c = BoardState(board: List.of(['', 'K', 'k', '']), turn: .white);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('Piece colour helpers & PieceSet', () {
    test('playerForPiece distinguishes white, black, empty, and neutral', () {
      expect(playerForPiece('Q'), Colour.white);
      expect(playerForPiece('q'), Colour.black);
      expect(playerForPiece('*'), Colour.neutralPassive);
      expect(playerForPiece('', .black), Colour.black);
    });

    testWidgets('PieceSet falls back safely on missing symbols', (
      tester,
    ) async {
      final set = PieceSet(
        pieces: {'K': (_) => const Text('King')},
      );
      expect(PieceSet.extendedSymbols, contains('F'));

      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Builder(
            builder: (context) => Column(
              children: [
                set.piece(context, 'K'),
                set.piece(context, '*'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('King'), findsOneWidget);
      expect(find.text('*'), findsOneWidget);
    });
  });
}
