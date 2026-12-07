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
      expect(find.byType(SlideTransition), findsNothing);

      // Horizontal move along an empty rank (0 -> 5): must animate (#22).
      await tester.pumpWidget(
        buildPieces(BoardState(board: after, lastFrom: 0, lastTo: 5)),
      );
      expect(find.byType(SlideTransition), findsOneWidget);
      await tester.pumpAndSettle();

      // Orientation flip with same board: must NOT re-animate.
      await tester.pumpWidget(
        buildPieces(
          BoardState(board: after, lastFrom: 0, lastTo: 5, orientation: .black),
        ),
      );
      expect(find.byType(SlideTransition), findsNothing);
    });

    testWidgets(
      'plays multi-piece animations, explode shards, and custom animations',
      (
        tester,
      ) async {
        final before = List.filled(64, '');
        before[60] = 'K'; // e1
        before[63] = 'R'; // h1
        before[28] = 'q'; // e5 (will explode)

        final after = List.filled(64, '');
        after[62] = 'K'; // g1
        after[61] = 'R'; // f1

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

        // Castling (2 slides) + exploded queen (5 shards) simultaneously.
        await tester.pumpWidget(
          buildPieces(
            BoardState(
              board: after,
              animations: const [
                SlideAnimation(from: 60, to: 62),
                SlideAnimation(from: 63, to: 61),
                ExplodeAnimation(square: 28, piece: 'q', shards: 5),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(SlideTransition), findsNWidgets(2));
        expect(find.byType(ClipPath), findsNWidgets(5));

        // After completion, transient shards and slides unmount cleanly.
        await tester.pumpAndSettle();
        expect(find.byType(SlideTransition), findsNothing);
        expect(find.byType(ClipPath), findsNothing);

        // CustomPieceAnimation works inline on a live piece.
        await tester.pumpWidget(
          buildPieces(
            BoardState(
              board: after,
              animations: [
                CustomPieceAnimation(
                  square: 62,
                  builder: (_, _, child, _) => KeyedSubtree(
                    key: const ValueKey('custom-anim'),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byKey(const ValueKey('custom-anim')), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('custom-anim')), findsNothing);
      },
    );

    testWidgets('animateDiff auto-diffs arbitrary position transitions', (
      tester,
    ) async {
      final posA = List.filled(64, '');
      posA[60] = 'K';
      posA[63] = 'R';
      posA[28] = 'q';

      final posB = List.filled(64, '');
      posB[62] = 'K'; // slid from 60
      posB[61] = 'R'; // slid from 63
      // q on 28 vanished (FadeOut), new N on 45 appeared (Drop)
      posB[45] = 'N';

      Widget buildPieces(BoardState state) => Directionality(
        textDirection: .ltr,
        child: Overlay.wrap(
          child: SizedBox(
            width: 400,
            height: 400,
            child: BoardPieces(
              pieceSet: PieceSet.letters(),
              state: state,
              animateDiff: true,
            ),
          ),
        ),
      );

      await tester.pumpWidget(buildPieces(BoardState(board: posA)));
      await tester.pumpWidget(buildPieces(BoardState(board: posB)));
      await tester.pump(const Duration(milliseconds: 50));

      // K and R both slide, q fades out (Opacity), N drops in (Opacity).
      expect(find.byType(SlideTransition), findsNWidgets(2));
      expect(find.byType(Opacity), findsNWidgets(2));

      await tester.pumpAndSettle();
      expect(find.byType(SlideTransition), findsNothing);
      expect(find.byType(Opacity), findsNothing);
    });

    test(
      'PieceAnimation.diff pairs closest pieces and supports custom factories',
      () {
        final from = List.filled(64, '');
        from[52] = 'P'; // e2
        from[51] = 'P'; // d2
        from[28] = 'q'; // e5 (removed)

        final to = List.filled(64, '');
        to[36] = 'P'; // e4 (closest to e2)
        to[43] = 'P'; // d3 (closest to d2)
        to[12] = 'N'; // e7 (appeared)

        final anims = PieceAnimation.diff(
          from,
          to,
          onRemove: (sq, piece) => ExplodeAnimation(square: sq, piece: piece),
        );

        expect(
          anims,
          unorderedEquals(const [
            SlideAnimation(from: 52, to: 36),
            SlideAnimation(from: 51, to: 43),
            ExplodeAnimation(square: 28, piece: 'q'),
            DropAnimation(square: 12),
          ]),
        );
      },
    );
  });

  group('BoardTargets & Dragging', () {
    testWidgets(
      'uses a single board-level DragTarget and no piece GestureDetectors',
      (
        tester,
      ) async {
        final board = List.filled(64, '');
        board[52] = 'P';
        board[12] = 'p';

        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: Overlay.wrap(
              child: Align(
                alignment: .topLeft,
                child: SizedBox(
                  width: 400,
                  height: 400,
                  child: BoardWidget(
                    state: BoardState(board: board),
                    pieceSet: PieceSet.letters(),
                    onTap: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(DragTarget<PartialMove>), findsOneWidget);
        expect(find.byType(GestureDetector), findsNothing);
      },
    );

    testWidgets(
      'invalid on-board drop fires onDragCancel and preserves next MoveAnimation',
      (tester) async {
        final board1 = List.filled(64, '');
        board1[52] =
            'P'; // e2 (row 6, col 4 -> centre at (225, 325) on 400x400)
        final board2 = List.filled(64, '');
        board2[36] = 'P'; // e4 (row 4, col 4)

        final cancelled = <int>[];
        final accepted = <(PartialMove, int)>[];

        Widget buildBoard(BoardState state) => Directionality(
          textDirection: .ltr,
          child: Overlay.wrap(
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: 400,
                height: 400,
                child: BoardWidget(
                  state: state,
                  pieceSet: PieceSet.letters(),
                  dragFeedbackOffset: .zero,
                  validateDrag: (_, to) => to == 36, // only e4 is valid
                  acceptDrag: (m, to) => accepted.add((m, to)),
                  onDragCancel: cancelled.add,
                ),
              ),
            ),
          ),
        );

        await tester.pumpWidget(buildBoard(BoardState(board: board1)));

        // Drag e2 (225, 325) to invalid square d2 (175, 325) and drop.
        final gesture = await tester.startGesture(const Offset(225, 325));
        await tester.pump();
        await gesture.moveTo(const Offset(175, 325));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(accepted, isEmpty);
        expect(cancelled, [52]);

        // Subsequent non-drag move (e.g. tap-to-move) must still animate.
        await tester.pumpWidget(
          buildBoard(BoardState(board: board2, lastFrom: 52, lastTo: 36)),
        );
        expect(find.byType(SlideTransition), findsOneWidget);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('updates DragTargetFeedback on hover and clears on drop', (
      tester,
    ) async {
      final board = List.filled(64, '');
      board[52] = 'P'; // e2: (225, 325)

      final events = <(int, bool)>[];
      final feedback = _RecordingFeedback(events);

      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Overlay.wrap(
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: 400,
                height: 400,
                child: BoardWidget(
                  state: BoardState(board: board),
                  pieceSet: PieceSet.letters(),
                  dragFeedbackOffset: .zero,
                  validateDrag: (_, to) => to == 36, // e4 valid
                  acceptDrag: (_, _) {},
                  dragTargetFeedback: feedback,
                ),
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(const Offset(225, 325));
      await tester.pump();

      // Hover over invalid square e3 (square 44, centre (225, 275)).
      await gesture.moveTo(const Offset(225, 275));
      await tester.pump();
      expect(events.last, (44, false));

      // Hover over valid square e4 (square 36, centre (225, 225)).
      await gesture.moveTo(const Offset(225, 225));
      await tester.pump();
      expect(events.last, (36, true));
      expect(find.byKey(const ValueKey('hover-feedback')), findsOneWidget);

      // Drop clears hover feedback.
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('hover-feedback')), findsNothing);
    });

    testWidgets(
      'quick tap with small jitter does not start drag or flash feedback',
      (tester) async {
        final board = List.filled(64, '');
        board[52] = 'P'; // e2: (225, 325)

        final tapped = <int>[];
        final cancelled = <int>[];
        final hoverEvents = <(int, bool)>[];

        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: Overlay.wrap(
              child: Align(
                alignment: .topLeft,
                child: SizedBox(
                  width: 400,
                  height: 400,
                  child: BoardWidget(
                    state: BoardState(board: board),
                    pieceSet: PieceSet.letters(),
                    onTap: tapped.add,
                    onDragCancel: cancelled.add,
                    dragTargetFeedback: _RecordingFeedback(hoverEvents),
                  ),
                ),
              ),
            ),
          ),
        );

        // Press, jitter by 2px (under the 4px threshold), and release.
        final gesture = await tester.startGesture(const Offset(225, 325));
        await tester.pump();
        await gesture.moveBy(const Offset(2, 0));
        await tester.pump();
        // Piece should NOT have switched to childWhenDragging (Opacity 0.5).
        expect(find.byType(Opacity), findsNothing);
        expect(hoverEvents, isEmpty);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(tapped, [52]);
        expect(cancelled, isEmpty);
      },
    );
  });

  group('PieceSelector customisation', () {
    testWidgets(
      'clamps horizontal selector to board edges and supports builders',
      (
        tester,
      ) async {
        const data = PieceSelectorData(
          square: 7, // h8 (top-right corner on 400x400 board)
          startLight: false,
          pieces: ['Q', 'R', 'B', 'N'],
        );
        int? selected;

        // Horizontal selector anchored at top-right corner must clamp inside 400px width.
        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: 400,
                height: 400,
                child: Stack(
                  children: [
                    PositionedPieceSelector(
                      data: data,
                      boardState: BoardState(board: List.filled(64, '')),
                      boardSize: .standard,
                      theme: .blueGrey,
                      pieceSet: PieceSet.letters(),
                      squareSize: 50,
                      config: const PieceSelectorConfig(
                        direction: .horizontal,
                        anchor: .square,
                      ),
                      onTap: (i) => selected = i,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final rect = tester.getRect(find.byType(PieceSelector));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(400));
        expect(rect.width, 200);
        expect(rect.height, 50);

        // Custom builder receives pieces and onSelect callback.
        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: SizedBox(
              width: 400,
              height: 400,
              child: Stack(
                children: [
                  PositionedPieceSelector(
                    data: data,
                    boardState: BoardState(board: List.filled(64, '')),
                    boardSize: .standard,
                    theme: .blueGrey,
                    pieceSet: PieceSet.letters(),
                    squareSize: 50,
                    config: PieceSelectorConfig(
                      anchor: .center,
                      builder: (_, _, pieces, _, onSelect) => GestureDetector(
                        key: const ValueKey('custom-selector'),
                        onTap: () => onSelect(2),
                        child: Row(mainAxisSize: .min, children: pieces),
                      ),
                    ),
                    onTap: (i) => selected = i,
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('custom-selector')));
        expect(selected, 2);
      },
    );
  });

  group('PieceSelector customisation', () {
    testWidgets(
      'clamps horizontal selector to board edges and supports builders',
      (
        tester,
      ) async {
        const data = PieceSelectorData(
          square: 7, // h8 (top-right corner on 400x400 board)
          startLight: false,
          pieces: ['Q', 'R', 'B', 'N'],
        );
        int? selected;

        // Horizontal selector anchored at top-right corner must clamp inside 400px width.
        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: 400,
                height: 400,
                child: Stack(
                  children: [
                    PositionedPieceSelector(
                      data: data,
                      boardState: BoardState(board: List.filled(64, '')),
                      boardSize: .standard,
                      theme: .blueGrey,
                      pieceSet: PieceSet.letters(),
                      squareSize: 50,
                      config: const PieceSelectorConfig(
                        direction: .horizontal,
                        anchor: .square,
                      ),
                      onTap: (i) => selected = i,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final rect = tester.getRect(find.byType(PieceSelector));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(400));
        expect(rect.width, 200);
        expect(rect.height, 50);

        // Custom builder receives pieces and onSelect callback.
        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: SizedBox(
              width: 400,
              height: 400,
              child: Stack(
                children: [
                  PositionedPieceSelector(
                    data: data,
                    boardState: BoardState(board: List.filled(64, '')),
                    boardSize: .standard,
                    theme: .blueGrey,
                    pieceSet: PieceSet.letters(),
                    squareSize: 50,
                    config: PieceSelectorConfig(
                      anchor: .center,
                      builder: (_, _, pieces, _, onSelect) => GestureDetector(
                        key: const ValueKey('custom-selector'),
                        onTap: () => onSelect(2),
                        child: Row(mainAxisSize: .min, children: pieces),
                      ),
                    ),
                    onTap: (i) => selected = i,
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('custom-selector')));
        expect(selected, 2);
      },
    );
  });

  group('RegionOverlay', () {
    testWidgets('mounts custom squareBuilder only for squares inside region', (
      tester,
    ) async {
      // 2x2 centre hill (d4, e4, d5, e5): files 3..4, ranks 3..4.
      final hill = BoardRegion.lrbt(3, 4, 3, 4);
      final builtSquares = <int>[];

      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Overlay.wrap(
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: 400,
                height: 400,
                child: BoardWidget(
                  state: BoardState(board: List.filled(64, '')),
                  pieceSet: PieceSet.letters(),
                  underlays: [
                    RegionOverlay(
                      region: hill,
                      fillColor: const Color(0x44FFAA00),
                      borderColor: const Color(0xFFFFAA00),
                      squareBuilder: (_, sq, _) {
                        builtSquares.add(sq);
                        return SizedBox.expand(key: ValueKey('hill-$sq'));
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(builtSquares, hasLength(4));
      for (final sq in builtSquares) {
        expect(find.byKey(ValueKey('hill-$sq')), findsOneWidget);
      }
    });
  });

  group('Blocked squares (*)', () {
    testWidgets(
      'hides * pieces by default and renders custom * widget when provided',
      (
        tester,
      ) async {
        final board = List.filled(64, '');
        board[0] = '*';
        board[1] = '*';
        board[60] = 'N';

        Widget buildBoard(PieceSet pieceSet) => Directionality(
          textDirection: .ltr,
          child: Overlay.wrap(
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: 400,
                height: 400,
                child: BoardWidget(
                  state: BoardState(board: board),
                  pieceSet: pieceSet,
                ),
              ),
            ),
          ),
        );

        // Default PieceSet without '*': only N is mounted as a PieceWidget.
        await tester.pumpWidget(buildBoard(PieceSet.letters()));
        expect(find.byType(PieceWidget), findsOneWidget);

        // Custom PieceSet with '*': mounts all 3 (N + 2 custom blockers).
        final withBlocker = PieceSet(
          pieces: {
            ...PieceSet.letters().pieces,
            '*': (_) => const SizedBox(key: ValueKey('custom-blocker')),
          },
        );
        await tester.pumpWidget(buildBoard(withBlocker));
        expect(find.byType(PieceWidget), findsNWidgets(3));
        expect(find.byKey(const ValueKey('custom-blocker')), findsNWidgets(2));
      },
    );
  });
}

class const _RecordingFeedback(final List<(int, bool)> events)
    extends DragTargetFeedback {
  @override
  Widget? build({
    required BuildContext context,
    required int id,
    required double squareSize,
    required List<PartialMove?> accepted,
    required List<dynamic> rejected,
  }) {
    events.add((id, accepted.isNotEmpty));
    return const SizedBox.expand(key: ValueKey('hover-feedback'));
  }
}
