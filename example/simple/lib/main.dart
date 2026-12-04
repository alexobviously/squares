import 'dart:math';

import 'package:bishop/bishop.dart';
import 'package:material_ui/material_ui.dart';
import 'package:squares/squares.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const App());
}

class const App({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Squares Example',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const HomePage(),
    );
  }
}

class const HomePage({super.key}) extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Game game;
  late SquaresState state;
  Colour player = .white;
  bool aiThinking = false;
  bool flipBoard = false;

  @override
  void initState() {
    _resetGame(false);
    super.initState();
  }

  void _resetGame([bool ss = true]) {
    game = Game(variant: .standard());
    state = game.squaresState(player);
    aiThinking = false;
    if (ss) setState(() {});
    if (state.state == .theirTurn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAiMove());
    }
  }

  void _flipBoard() => setState(() => flipBoard = !flipBoard);

  void _onMove(Move move) {
    bool result = game.makeMove(move);
    if (result) {
      setState(() => state = game.squaresState(player));
    }
    _maybeAiMove();
  }

  Future<void> _maybeAiMove() async {
    if (state.state != .theirTurn || aiThinking) return;
    final currentGame = game;
    setState(() => aiThinking = true);
    await Future.delayed(
      Duration(milliseconds: Random().nextInt(4750) + 250),
    );
    if (!mounted || game != currentGame) return;
    game.makeRandomMove();
    setState(() {
      aiThinking = false;
      state = game.squaresState(player);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Squares Example'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: BoardController(
                    state: flipBoard ? state.board.flipped() : state.board,
                    playState: state.state,
                    variant: state.variant,
                    pieceSet: PieceSet.merida(),
                    theme: BoardTheme.brown,
                    moves: state.moves,
                    onMove: _onMove,
                    onPremove: _onMove,
                    markerTheme: MarkerTheme(
                      empty: MarkerTheme.dot,
                      piece: MarkerTheme.corners(),
                    ),
                    promotionBehaviour: PromotionBehaviour.autoPremove,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            OutlinedButton(
              onPressed: _resetGame,
              child: const Text('New Game'),
            ),
            IconButton(
              onPressed: _flipBoard,
              icon: const Icon(Icons.rotate_left),
            ),
          ],
        ),
      ),
    );
  }
}
