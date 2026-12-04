import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squares/squares.dart';

void main() {
  group('BoardScope & BoardLayoutBuilder', () {
    testWidgets('provides squareSize via BoardScope and updates on resize', (
      tester,
    ) async {
      double? reportedSize;
      BoardScope? reportedScope;

      Widget buildBoard(double boardPx) => Directionality(
        textDirection: .ltr,
        child: Overlay.wrap(
          child: Align(
            alignment: .topLeft,
            child: SizedBox(
              width: boardPx,
              height: boardPx,
              child: BoardWidget(
                state: BoardState(board: List.filled(64, '')),
                pieceSet: PieceSet.letters(),
                overlays: [
                  BoardLayoutBuilder(
                    builder: (context, squareSize) {
                      reportedSize = squareSize;
                      reportedScope = BoardScope.maybeOf(context);
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(buildBoard(400));
      expect(reportedScope, isNotNull);
      expect(reportedSize, 50.0);

      await tester.pumpWidget(buildBoard(240));
      expect(reportedSize, 30.0);
    });

    testWidgets('falls back to LayoutBuilder when rendered standalone', (
      tester,
    ) async {
      double? reportedSize;
      BoardScope? reportedScope;

      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Align(
            alignment: .topLeft,
            child: SizedBox(
              width: 360,
              height: 400,
              child: BoardLayoutBuilder(
                size: BoardSize.xiangqi, // 9x10
                builder: (context, squareSize) {
                  reportedSize = squareSize;
                  reportedScope = BoardScope.maybeOf(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      expect(reportedScope, isNull);
      expect(reportedSize, 40.0);
    });
  });

  group('BoardBackground', () {
    testWidgets('mounts markers only for valid in-board squares', (
      tester,
    ) async {
      final markerKey = GlobalKey();
      int markerBuilds = 0;
      final markerTheme = MarkerTheme(
        empty: (_, _, _) {
          markerBuilds++;
          return const SizedBox.shrink();
        },
        piece: (_, _, _) {
          markerBuilds++;
          return SizedBox(key: markerKey);
        },
      );

      Widget buildBg(Map<int, Marker> markers) => Directionality(
        textDirection: .ltr,
        child: SizedBox(
          width: 400,
          height: 400,
          child: BoardBackground(
            markers: markers,
            markerTheme: markerTheme,
          ),
        ),
      );

      await tester.pumpWidget(buildBg(const {}));
      expect(markerBuilds, 0);

      await tester.pumpWidget(
        buildBg({
          12: Marker.empty(.selected),
          28: Marker.piece(.selected),
          999: Marker.empty(.selected), // out of bounds, ignored
        }),
      );
      expect(markerBuilds, 2);
      expect(find.byKey(markerKey), findsOneWidget);
    });

    testWidgets('cross-fades highlights cleanly and supports Duration.zero', (
      tester,
    ) async {
      Widget buildBg(
        Map<int, HighlightType> highlights, {
        Duration duration = const Duration(milliseconds: 100),
      }) => Directionality(
        textDirection: .ltr,
        child: SizedBox(
          width: 400,
          height: 400,
          child: BoardBackground(
            highlights: highlights,
            highlightDuration: duration,
          ),
        ),
      );

      await tester.pumpWidget(buildBg(const {}));
      await tester.pumpWidget(buildBg({12: .selected}));
      // Mid-animation at 50ms, then settled.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        buildBg({28: .previous}, duration: .zero),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('BoardPieces', () {
    testWidgets('mounts PieceWidgets only for occupied squares', (
      tester,
    ) async {
      final board = List.filled(64, '');
      board[0] = 'k';
      board[63] = 'K';

      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Overlay.wrap(
            child: SizedBox(
              width: 400,
              height: 400,
              child: BoardPieces(
                pieceSet: PieceSet.letters(),
                state: BoardState(board: board),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(PieceWidget), findsNWidgets(2));
    });

    testWidgets('animates horizontal rank moves (#22) but not board flips', (
      tester,
    ) async {
      final before = List.filled(64, '');
      before[0] = 'R';
      before[63] = 'K';

      final after = List.filled(64, '');
      after[5] = 'R';
      after[63] = 'K';

      Widget buildPieces(BoardState state) => Directionality(
        textDirection: .ltr,
        child: Overlay.wrap(
          child: SizedBox(
            width: 400,
            height: 400,
            child: BoardPieces(
              pieceSet: PieceSet.letters(),
              state: state,
            ),
          ),
        ),
      );

      await tester.pumpWidget(buildPieces(BoardState(board: before)));
      expect(find.byType(MoveAnimation), findsNothing);

      // Horizontal move along an empty rank (0 -> 5): must animate (#22).
      await tester.pumpWidget(
        buildPieces(BoardState(board: after, lastFrom: 0, lastTo: 5)),
      );
      expect(find.byType(MoveAnimation), findsOneWidget);
      await tester.pumpAndSettle();

      // Orientation flip with same board: must NOT re-animate.
      await tester.pumpWidget(
        buildPieces(
          BoardState(board: after, lastFrom: 0, lastTo: 5, orientation: .black),
        ),
      );
      expect(find.byType(MoveAnimation), findsNothing);
    });
  });
}
