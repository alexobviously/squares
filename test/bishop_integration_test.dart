import 'package:bishop/bishop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squares/squares.dart';

void main() {
  group('SquaresGameExtensions & SquaresState', () {
    test('builds boardState with last move, check, and checkmate', () {
      final game = Game(variant: .standard());
      // Fool's mate: 1. f3 e5 2. g4 Qh4#
      expect(game.makeMoveString('f2f3'), isTrue);
      expect(game.makeMoveString('e7e5'), isTrue);
      expect(game.makeMoveString('g2g4'), isTrue);
      expect(game.makeMoveString('d8h4'), isTrue);

      final sqState = game.squaresState(.white);
      expect(sqState.state, PlayState.finished);
      expect(sqState.result, isA<WonGameCheckmate>());
      expect(sqState.board.lastFrom, game.size.denseSquareNumber('d8'));
      expect(sqState.board.lastTo, game.size.denseSquareNumber('h4'));
      expect(sqState.board.checkSquare, game.size.denseSquareNumber('e1'));
      expect(sqState.history.length, 4);
    });

    test('canMove respects perspective player', () {
      final game = Game(variant: .standard());
      final whiteState = game.squaresState(.white);
      expect(whiteState.canMove(.white), isTrue);
      expect(whiteState.canMove(.black), isFalse);

      final blackState = game.squaresState(.black);
      expect(blackState.canMove(.black), isFalse);
      expect(blackState.canMove(.white), isTrue);
    });

    test('boardState handles PassMove without throwing', () {
      final variant = Variant.standard().copyWith(
        passOptions: PassOptions.standard,
      );
      final game = Game(variant: variant);
      final pass = game.generateLegalMoves().whereType<PassMove>().first;
      expect(game.makeMove(pass), isTrue);

      final board = game.boardState(.white);
      expect(board.lastFrom, isNull);
      expect(board.lastTo, isNull);
      expect(board.turn, Colour.black);
    });

    test('buildSquaresState honours InvalidMoveBehaviour', () {
      expect(
        buildSquaresState(moves: ['e2e4', 'e7e5']),
        isNotNull,
      );
      expect(
        buildSquaresState(
          moves: ['e2e4', 'invalid'],
          invalidMoveBehaviour: .returnNull,
        ),
        isNull,
      );
      expect(
        () => buildSquaresState(
          moves: ['e2e4', 'invalid'],
          invalidMoveBehaviour: .throwException,
        ),
        throwsException,
      );
    });
  });

  group('SquaresMoveExtension & resolvePremove', () {
    test('maps promotions and picks bestPromo by hierarchy', () {
      final game = Game(
        variant: .standard(),
        fen: '8/4P3/8/8/8/8/k7/4K3 w - - 0 1',
      );
      final moves = game.generateLegalMoves().promoMoves;
      expect(moves.length, 4);
      final best = moves.bestPromo(game.variant, Squares.defaultPieceHierarchy);
      expect(best?.promoSymbol(game.variant), 'q');
    });

    test('maps Crazyhouse drops to Squares.hand and drop symbol', () {
      final game = Game(
        variant: CommonVariants.crazyhouse(),
        fen: '4k3/8/8/8/8/8/8/4K3[N] w - - 0 1',
      );
      final drops = game.generateLegalMoves().handDropMoves;
      expect(drops, isNotEmpty);
      final sample = drops.first;
      expect(sample.denseFrom(game.variant), Squares.hand);
      expect(sample.dropSymbol(game.variant), 'n');
      expect(
        sample.denseDropSquare(game.variant),
        sample.denseTo(game.variant),
      );
    });

    test('maps Seirawan flex gating moves', () {
      final game = Game(variant: CommonVariants.seirawan());
      final gating = game.generateLegalMoves().flexGatingMoves(game.variant);
      expect(gating, isNotEmpty);
      final move = gating.first;
      expect(move.isFlexGate(game.variant), isTrue);
      expect(move.dropSymbol(game.variant), anyOf('h', 'e'));
      expect(
        move.denseGatingSquare(game.variant),
        move.denseFrom(game.variant),
      );
    });

    test('resolvePremove upgrades a quiet premove into a legal capture', () {
      // Black to move; white premoves Qd1->d5 while d5 is empty.
      // Black then plays d7->d5, so Qd1xd5 becomes a capture.
      final game = Game(
        variant: .standard(),
        fen: '4k3/3p4/8/8/8/8/8/3QK3 b - - 0 1',
      );
      final d1 = game.size.denseSquareNumber('d1');
      final d5 = game.size.denseSquareNumber('d5');
      final premove = game
          .generatePremoves()
          .fromDense(d1, game.variant)
          .toDense(d5, game.variant)
          .first;
      expect(premove.capture, isFalse);

      expect(game.makeMoveString('d7d5'), isTrue);
      final resolved = game.resolvePremove(premove);
      expect(resolved, isNotNull);
      expect(resolved!.capture, isTrue);
      expect(game.makeMove(resolved), isTrue);
    });

    test('resolvePremove returns null when opponent invalidates premove', () {
      // Black to move; white premoves e2->e4. Black plays Qe1+ delivering check.
      final game = Game(
        variant: .standard(),
        fen: '4k3/8/8/8/8/8/4P3/q3K3 b - - 0 1',
      );
      final e2 = game.size.denseSquareNumber('e2');
      final e4 = game.size.denseSquareNumber('e4');
      final premove = game
          .generatePremoves()
          .fromDense(e2, game.variant)
          .toDense(e4, game.variant)
          .first;

      // Move queen to a1->e1? Wait: a1 already checks e1! Move queen from a2->a1.
      final checkGame = Game(
        variant: .standard(),
        fen: '4k3/8/8/8/8/8/q3P3/4K3 b - - 0 1',
      );
      expect(checkGame.makeMoveString('a2a1'), isTrue);
      expect(checkGame.inCheck, isTrue);
      expect(checkGame.resolvePremove(premove), isNull);
    });

    test('generates castling, en passant, drop, and Atomic animations', () {
      // Castling: king e1->g1 + rook h1->f1.
      final castle = Game(
        variant: .standard(),
        fen: '4k3/8/8/8/8/8/8/4K2R w K - 0 1',
      );
      expect(castle.makeMoveString('e1g1'), isTrue);
      final castleAnims = castle.boardState().animations;
      expect(castleAnims, hasLength(2));
      expect(
        castleAnims,
        containsAll([
          SlideAnimation(
            from: castle.size.denseSquareNumber('e1'),
            to: castle.size.denseSquareNumber('g1'),
          ),
          SlideAnimation(
            from: castle.size.denseSquareNumber('h1'),
            to: castle.size.denseSquareNumber('f1'),
          ),
        ]),
      );

      // En passant: white pawn e5xd6 fades out black pawn on d5.
      final ep = Game(
        variant: .standard(),
        fen: '4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1',
      );
      expect(ep.makeMoveString('e5d6'), isTrue);
      final epAnims = ep.boardState().animations;
      expect(
        epAnims,
        containsAll([
          SlideAnimation(
            from: ep.size.denseSquareNumber('e5'),
            to: ep.size.denseSquareNumber('d6'),
          ),
          FadeOutAnimation(
            square: ep.size.denseSquareNumber('d5'),
            piece: 'p',
          ),
        ]),
      );

      // Crazyhouse hand drop produces DropAnimation.
      final zh = Game(
        variant: CommonVariants.crazyhouse(),
        fen: '4k3/8/8/8/8/8/8/4K3[N] w - - 0 1',
      );
      final drop = zh.generateLegalMoves().handDropMoves.first;
      expect(zh.makeMove(drop), isTrue);
      expect(
        zh.boardState().animations,
        [DropAnimation(square: drop.denseTo(zh.variant))],
      );

      // Atomic capture explodes attacker, victim, and adjacent non-pawns
      // while sparing immune adjacent pawns.
      final atomic = Game(
        variant: CommonVariants.atomic(),
        fen: '4k3/3prn2/4P3/3N4/8/8/8/4K3 w - - 0 1',
      );
      // White knight on d5 captures black rook on e7? Wait: d5->e7 is a knight move!
      // Adjacent to e7: d7 (pawn, immune), f7 (knight, blasted), e6 (white pawn, immune).
      expect(atomic.makeMoveString('d5e7'), isTrue);
      final atomicAnims = atomic.boardState().animations;
      final explodedSquares = atomicAnims
          .whereType<ExplodeAnimation>()
          .map((a) => (a.square, a.piece))
          .toList();
      expect(
        explodedSquares,
        containsAll([
          (atomic.size.denseSquareNumber('e7'), 'N'), // attacker suicide
          (atomic.size.denseSquareNumber('e7'), 'r'), // captured rook
          (atomic.size.denseSquareNumber('f7'), 'n'), // blasted neighbour
        ]),
      );
      // Adjacent pawns on d7 and e6 are immune in Atomic and must not explode.
      expect(
        explodedSquares.map((e) => e.$1),
        isNot(contains(atomic.size.denseSquareNumber('d7'))),
      );
      expect(
        explodedSquares.map((e) => e.$1),
        isNot(contains(atomic.size.denseSquareNumber('e6'))),
      );
    });

    test('squaresState supports animation overrides and animationBuilder', () {
      final game = Game(variant: .standard());
      expect(game.makeMoveString('e2e4'), isTrue);
      final beforeUndo = game.boardSymbols();

      // Customising via animationBuilder (e.g. adding an extra animation).
      final extra = const DropAnimation(square: 0);
      final built = game.squaresState(
        .white,
        animationBuilder: (_, defaults) => [...defaults, extra],
      );
      expect(built.board.animations, contains(extra));

      // Overriding animations on undo using PieceAnimation.diff.
      game.undo();
      final afterUndo = game.squaresState(
        .white,
        animations: PieceAnimation.diff(beforeUndo, game.boardSymbols()),
      );
      expect(
        afterUndo.board.animations,
        [
          SlideAnimation(
            from: game.size.denseSquareNumber('e4'),
            to: game.size.denseSquareNumber('e2'),
          ),
        ],
      );
      expect(afterUndo.board.lastFrom, isNull);
      expect(afterUndo.board.lastTo, isNull);
    });
  });
}
