import 'package:bishop/bishop.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squares/squares.dart';

const double _boardPx = 400.0;

/// Returns the global center offset of square [alg] on an 8x8 board rendered at
/// the top-left of a [_boardPx]x[_boardPx] box.
Offset _squareCenter(
  String alg, {
  BoardSize size = .standard,
  Colour orientation = .white,
}) {
  final sq = size.denseSquareNumber(alg);
  int rank = size.v - size.denseRank(sq); // 0 at top for white
  int file = size.denseFile(sq); // 0 at left for white
  if (orientation == .black) {
    rank = size.v - rank - 1;
    file = size.h - file - 1;
  }
  final sqSize = _boardPx / size.h;
  return Offset((file + 0.5) * sqSize, (rank + 0.5) * sqSize);
}

Widget _wrapBoard(Widget child) => Directionality(
  textDirection: .ltr,
  child: Overlay.wrap(
    child: Align(
      alignment: .topLeft,
      child: SizedBox(
        width: _boardPx,
        height: _boardPx,
        child: child,
      ),
    ),
  ),
);

void main() {
  final pieceSet = PieceSet.letters();

  group('BoardController black-box interactions', () {
    testWidgets('tap-to-move works for white and flipped black orientation', (
      tester,
    ) async {
      final game = Game(variant: .standard());
      Move? played;

      await tester.pumpWidget(
        _wrapBoard(
          BoardController(
            state: game.boardState(.white),
            playState: .ourTurn,
            variant: game.variant,
            pieceSet: pieceSet,
            moves: game.generateLegalMoves(),
            onMove: (m) => played = m,
          ),
        ),
      );

      await tester.tapAt(_squareCenter('e2'));
      await tester.pump();
      await tester.tapAt(_squareCenter('e4'));
      await tester.pump();

      expect(played, isNotNull);
      expect(game.toAlgebraic(played!), 'e2e4');

      // Now make e2e4 and test black orientation tap-to-move (e7->e5).
      game.makeMove(played!);
      played = null;

      await tester.pumpWidget(
        _wrapBoard(
          BoardController(
            state: game.boardState(.black),
            playState: .ourTurn,
            variant: game.variant,
            pieceSet: pieceSet,
            moves: game.generateLegalMoves(),
            onMove: (m) => played = m,
          ),
        ),
      );

      await tester.tapAt(_squareCenter('e7', orientation: .black));
      await tester.pump();
      await tester.tapAt(_squareCenter('e5', orientation: .black));
      await tester.pump();

      expect(played, isNotNull);
      expect(game.toAlgebraic(played!), 'e7e5');
    });

    testWidgets('drag-to-move works and respects draggable: false (#24)', (
      tester,
    ) async {
      final game = Game(variant: .standard());
      Move? played;

      await tester.pumpWidget(
        _wrapBoard(
          BoardController(
            state: game.boardState(.white),
            playState: .ourTurn,
            variant: game.variant,
            pieceSet: pieceSet,
            moves: game.generateLegalMoves(),
            draggable: false,
            onMove: (m) => played = m,
          ),
        ),
      );

      final from = _squareCenter('e2');
      final to = _squareCenter('e4');
      await tester.dragFrom(from, to - from);
      await tester.pumpAndSettle();
      expect(played, isNull);

      await tester.pumpWidget(
        _wrapBoard(
          BoardController(
            state: game.boardState(.white),
            playState: .ourTurn,
            variant: game.variant,
            pieceSet: pieceSet,
            moves: game.generateLegalMoves(),
            draggable: true,
            onMove: (m) => played = m,
          ),
        ),
      );

      await tester.dragFrom(from, to - from);
      await tester.pumpAndSettle();
      expect(played, isNotNull);
      expect(game.toAlgebraic(played!), 'e2e4');
    });

    testWidgets(
      'tap king under check escapes to empty square and captures attacker (#25)',
      (tester) async {
        // White king on e1 checked by undefended black rook on e2.
        final game = Game(
          variant: .standard(),
          fen: '4k3/8/8/8/8/8/4r3/4K3 w - - 0 1',
        );
        expect(game.inCheck, isTrue);

        Move? played;
        await tester.pumpWidget(
          _wrapBoard(
            BoardController(
              state: game.boardState(.white),
              playState: .ourTurn,
              variant: game.variant,
              pieceSet: pieceSet,
              moves: game.generateLegalMoves(),
              onMove: (m) => played = m,
            ),
          ),
        );

        // Escape to empty square f1.
        await tester.tapAt(_squareCenter('e1'));
        await tester.pump();
        await tester.tapAt(_squareCenter('f1'));
        await tester.pump();
        expect(played, isNotNull);
        expect(game.toAlgebraic(played!), 'e1f1');

        // Capture checking rook on e2.
        played = null;
        await tester.tapAt(_squareCenter('e1'));
        await tester.pump();
        await tester.tapAt(_squareCenter('e2'));
        await tester.pump();
        expect(played, isNotNull);
        expect(game.toAlgebraic(played!), 'e1e2');
      },
    );

    testWidgets('promotion auto-selects best piece when alwaysAuto is set', (
      tester,
    ) async {
      final game = Game(
        variant: .standard(),
        fen: '8/4P3/8/8/8/8/k7/4K3 w - - 0 1',
      );
      Move? played;

      await tester.pumpWidget(
        _wrapBoard(
          BoardController(
            state: game.boardState(.white),
            playState: .ourTurn,
            variant: game.variant,
            pieceSet: pieceSet,
            moves: game.generateLegalMoves(),
            promotionBehaviour: .alwaysAuto,
            onMove: (m) => played = m,
          ),
        ),
      );

      await tester.tapAt(_squareCenter('e7'));
      await tester.pump();
      await tester.tapAt(_squareCenter('e8'));
      await tester.pump();

      expect(played, isNotNull);
      expect(game.toAlgebraic(played!), 'e7e8q');
    });

    testWidgets(
      'promotion selector dismisses on scrim tap and supports onRequestPieceSelection',
      (tester) async {
        final game = Game(
          variant: .standard(),
          fen: '8/4P3/8/8/8/8/k7/4K3 w - - 0 1',
        );
        Move? played;

        // 1. Default in-board selector: tapping outside dismisses it cleanly.
        await tester.pumpWidget(
          _wrapBoard(
            BoardController(
              state: game.boardState(.white),
              playState: .ourTurn,
              variant: game.variant,
              pieceSet: pieceSet,
              moves: game.generateLegalMoves(),
              promotionBehaviour: .alwaysSelect,
              onMove: (m) => played = m,
            ),
          ),
        );

        await tester.tapAt(_squareCenter('e7'));
        await tester.pump();
        await tester.tapAt(_squareCenter('e8'));
        await tester.pump();
        expect(find.byType(PieceSelector), findsOneWidget);

        // Tap outside the selector (a1): closes selector without playing a move.
        await tester.tapAt(_squareCenter('a1'));
        await tester.pump();
        expect(find.byType(PieceSelector), findsNothing);
        expect(played, isNull);

        // 2. Custom onRequestPieceSelection override (e.g. modal dialog).
        PieceSelectorData? requested;
        void Function(int?)? resolver;
        await tester.pumpWidget(
          _wrapBoard(
            BoardController(
              state: game.boardState(.white),
              playState: .ourTurn,
              variant: game.variant,
              pieceSet: pieceSet,
              moves: game.generateLegalMoves(),
              promotionBehaviour: .alwaysSelect,
              onMove: (m) => played = m,
              onRequestPieceSelection: (data, onSelect) {
                requested = data;
                resolver = onSelect;
              },
            ),
          ),
        );

        await tester.tapAt(_squareCenter('e7'));
        await tester.pump();
        await tester.tapAt(_squareCenter('e8'));
        await tester.pump();
        expect(find.byType(PieceSelector), findsNothing);
        expect(requested, isNotNull);

        // Pick Knight from the requested pieces.
        final knightIdx = requested!.pieces.indexOf('N');
        expect(knightIdx, greaterThanOrEqualTo(0));
        resolver!(knightIdx);
        await tester.pump();
        expect(played, isNotNull);
        expect(game.toAlgebraic(played!), 'e7e8n');
      },
    );

    testWidgets('tap-to-drop from HandWidget highlights and drops piece', (
      tester,
    ) async {
      final game = Game(
        variant: CommonVariants.crazyhouse(),
        fen: '4k3/8/8/8/8/8/8/4K3[N] w - - 0 1',
      );
      String? selectedHand;
      Move? played;

      Widget buildApp(StateSetter setState) => Directionality(
        textDirection: .ltr,
        child: Overlay.wrap(
          child: Align(
            alignment: .topLeft,
            child: Column(
              crossAxisAlignment: .start,
              children: [
                SizedBox(
                  width: _boardPx,
                  height: _boardPx,
                  child: BoardController(
                    state: game.boardState(.white),
                    playState: .ourTurn,
                    variant: game.variant,
                    pieceSet: pieceSet,
                    moves: game.generateLegalMoves(),
                    selectedHandPiece: selectedHand,
                    onClearHandSelection: () =>
                        setState(() => selectedHand = null),
                    onMove: (m) => played = m,
                  ),
                ),
                HandWidget(
                  squareSize: _boardPx / 8,
                  pieceSet: pieceSet,
                  pieces: const ['N'],
                  selectedPiece: selectedHand,
                  onTap: (symbol) => setState(
                    () => selectedHand = selectedHand == symbol ? null : symbol,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        StatefulBuilder(builder: (_, ss) => buildApp(ss)),
      );

      // Tap Knight in hand -> selects it and highlights hand tile.
      await tester.tap(
        find.descendant(
          of: find.byType(HandWidget),
          matching: find.byType(PieceWidget),
        ),
      );
      await tester.pump();
      expect(selectedHand, 'N');
      expect(
        find.descendant(
          of: find.byType(HandWidget),
          matching: find.byType(ColoredBox),
        ),
        findsOneWidget,
      );

      // Tap e4 on the board -> executes knight drop and clears hand selection.
      await tester.tapAt(_squareCenter('e4'));
      await tester.pump();
      expect(played, isNotNull);
      expect(game.toAlgebraic(played!), 'n@e4');
      expect(selectedHand, isNull);
    });

    testWidgets(
      'premove survives orientation flip and resolves to a legal move on ourTurn',
      (tester) async {
        // Black to move; white premoves Qd1->d5 while d5 is empty.
        final game = Game(
          variant: .standard(),
          fen: '4k3/3p4/8/8/8/8/8/3QK3 b - - 0 1',
        );
        Move? triggeredPremove;

        Widget buildController({required Colour orientation}) {
          final sq = game.squaresState(.white);
          return _wrapBoard(
            BoardController(
              state: sq.board.copyWith(orientation: orientation),
              playState: sq.state,
              variant: sq.variant,
              pieceSet: pieceSet,
              moves: sq.moves,
              onPremove: (m) => triggeredPremove = m,
            ),
          );
        }

        await tester.pumpWidget(buildController(orientation: .white));

        // Queue premove d1 -> d5.
        await tester.tapAt(_squareCenter('d1'));
        await tester.pump();
        await tester.tapAt(_squareCenter('d5'));
        await tester.pump();
        expect(triggeredPremove, isNull);

        // Flip board while still Black's turn: premove must NOT fire yet.
        await tester.pumpWidget(buildController(orientation: .black));
        await tester.pump();
        expect(triggeredPremove, isNull);

        // Black plays d7->d5; premove should now resolve to legal capture Qd1xd5.
        expect(game.makeMoveString('d7d5'), isTrue);
        await tester.pumpWidget(buildController(orientation: .black));
        await tester.pump();

        expect(triggeredPremove, isNotNull);
        expect(triggeredPremove!.capture, isTrue);
        expect(game.makeMove(triggeredPremove!), isTrue);
      },
    );

    testWidgets('invalidated premove is silently cancelled', (tester) async {
      final game = Game(
        variant: .standard(),
        fen: '4k3/8/8/8/8/8/q3P3/4K3 b - - 0 1',
      );
      Move? triggeredPremove;

      Widget buildController() {
        final sq = game.squaresState(.white);
        return _wrapBoard(
          BoardController(
            state: sq.board,
            playState: sq.state,
            variant: sq.variant,
            pieceSet: pieceSet,
            moves: sq.moves,
            onPremove: (m) => triggeredPremove = m,
          ),
        );
      }

      await tester.pumpWidget(buildController());

      // White premoves e2->e4.
      await tester.tapAt(_squareCenter('e2'));
      await tester.pump();
      await tester.tapAt(_squareCenter('e4'));
      await tester.pump();

      // Black delivers check Qa2->a1+, making e2->e4 illegal.
      expect(game.makeMoveString('a2a1'), isTrue);
      await tester.pumpWidget(buildController());
      await tester.pump();

      expect(triggeredPremove, isNull);
    });
  });
}
