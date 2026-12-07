import 'dart:math' as math;

import 'package:bishop/bishop.dart' as bp;
import 'package:flutter/services.dart';
import 'package:squares_complex/game_controller.dart';
import 'package:squares_complex/region_underlays.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:squares/squares.dart';

class const GamePage({
  super.key,
  required final GameController game,
  required final PieceSet pieceSet,
  required final PieceSet xiangqiPieceSet,
  required final BoardTheme theme,
  final MarkerTheme? markerTheme,
}) extends StatefulWidget {
  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  String? _selectedHandPiece;
  int? _selectedSquare;

  void _flipBoard() => widget.game.flipBoard();
  void _resign() => widget.game.resign();

  void _onMove(Move move) {
    setState(() {
      _selectedHandPiece = null;
      _selectedSquare = null;
    });
    widget.game.makeMove(move);
  }

  void _onPremove(Move move) {
    setState(() {
      _selectedHandPiece = null;
      _selectedSquare = null;
    });
    widget.game.makeMove(move);
  }

  void randomMove() {
    widget.game.randomMove();
  }

  @override
  Widget build(BuildContext context) {
    final variant = widget.game.variant;
    bool hands = variant?.handOptions.enableHands ?? false;
    return BlocBuilder<GameController, GameState>(
      bloc: widget.game,
      builder: (context, state) {
        Colour orientation = state.board.orientation;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const handGap = 4.0;
                    final extraVertical = hands ? handGap * 2 : 0.0;
                    final totalV = state.size.v + (hands ? 2 : 0);
                    final squareSize = math.min(
                      constraints.maxWidth / state.size.h,
                      math.max(0.0, constraints.maxHeight - extraVertical) /
                          totalV,
                    );
                    final boardWidth = squareSize * state.size.h;
                    final boardHeight = squareSize * state.size.v;

                    return Center(
                      child: SizedBox(
                        width: boardWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hands) ...[
                              _hand(orientation.opponent, state, squareSize),
                              const SizedBox(height: handGap),
                            ],
                            SizedBox(
                              width: boardWidth,
                              height: boardHeight,
                              child: BoardController(
                                state: state.board,
                                playState: state.state,
                                pieceSet: widget.game.isXiangqi
                                    ? widget.xiangqiPieceSet
                                    : widget.pieceSet,
                                theme: widget.theme,
                                variant: state.variant,
                                markerTheme: widget.markerTheme,
                                onMove: _onMove,
                                onPremove: _onPremove,
                                moves: state.moves,
                                selectedHandPiece: _selectedHandPiece,
                                onClearHandSelection: () =>
                                    setState(() => _selectedHandPiece = null),
                                onSelectionChanged: (sq) =>
                                    setState(() => _selectedSquare = sq),
                                underlays: buildRegionUnderlays(
                                  state,
                                  isXiangqi: widget.game.isXiangqi,
                                  selectedSquare: _selectedSquare,
                                ),
                                draggable: true,
                                dragFeedbackSize: kIsWeb ? 1.5 : 2.0,
                                dragFeedbackOffset: kIsWeb
                                    ? const Offset(0.0, 0.0)
                                    : const Offset(0.0, -1.0),
                                dragTargetFeedback:
                                    ColourDragTargetFeedback.fromTheme(
                                      theme: widget.theme,
                                      shape: widget.game.isXiangqi
                                          ? BoxShape.circle
                                          : BoxShape.rectangle,
                                    ),
                                background: widget.game.isXiangqi
                                    ? Squares.xiangqiBackground
                                    : null,
                                backgroundConfig: widget.game.isXiangqi
                                    ? BackgroundConfig.xiangqi
                                    : BackgroundConfig.standard,
                                labelConfig: widget.game.isXiangqi
                                    ? LabelConfig.disabled
                                    : LabelConfig.standard,
                                piecePadding: widget.game.isXiangqi
                                    ? 0.075
                                    : 0.0,
                              ),
                            ),
                            if (hands) ...[
                              const SizedBox(height: handGap),
                              _hand(orientation, state, squareSize),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton.icon(
                  label: const Text('Flip Board'),
                  icon: const Icon(Icons.swap_vert),
                  onPressed: _flipBoard,
                ),
                TextButton.icon(
                  label: const Text('Resign'),
                  icon: const Icon(Icons.flag),
                  onPressed: _resign,
                ),
                TextButton.icon(
                  onPressed: () =>
                      _copyToClipBoard(widget.game.game!.pgn(), 'PGN Copied'),
                  label: const Text('PGN'),
                  icon: const Icon(Icons.description),
                ),
              ],
            ),
            Container(
              color: widget.theme.lightSquare.withValues(alpha: 0.5),
              child: SelectableText(
                state.board.fen(state.size),
                textAlign: TextAlign.center,
                minLines: 2,
              ),
            ),
            if (state.result != null)
              Text(
                state.result!.readable,
                style: TextStyle(
                  fontSize: 16,
                  color: widget.theme.darkSquare,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        );
      },
    );
  }

  void _copyToClipBoard(String data, String snackbarString) async {
    await Clipboard.setData(ClipboardData(text: data));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(snackbarString)));
  }

  Widget _hand(Colour player, GameState state, double squareSize) {
    final activePlayer = state.board.playerForState(state.state);
    final canTap =
        player == activePlayer &&
        (state.state == .ourTurn || state.state == .theirTurn);
    return Container(
      color: widget.theme.lightSquare,
      child: HandWidget(
        theme: widget.theme,
        pieceSet: widget.pieceSet,
        pieces: state.hands[player],
        fixedPieces: widget.game.variant!.commonPieceSymbols.reversed
            .map((x) => player == .white ? x : x.toLowerCase())
            .toList(),
        squareSize: squareSize,
        badgeStyle: const BadgeStyle(badgeColor: Colors.blue),
        selectedPiece: canTap ? _selectedHandPiece : null,
        onTap: canTap
            ? (symbol) => setState(
                () => _selectedHandPiece = _selectedHandPiece == symbol
                    ? null
                    : symbol,
              )
            : null,
      ),
    );
  }
}
