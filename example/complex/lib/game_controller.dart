import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:squares/squares.dart';
import 'package:squares_complex/game_config.dart';

class GameController() extends Cubit<GameState> {
  this : super(.initial());
  bishop.Game? game;
  bishop.Engine? engine;
  Colour humanPlayer = .white;
  OpponentType opponentType = .ai;
  bishop.Variant? get variant => game?.variant.data;
  bool get isXiangqi => game?.variant.data.name == 'Xiangqi';

  void emitState([bool thinking = false]) {
    if (game == null) {
      emit(.initial());
      return;
    }
    bool canMove = game!.turn == humanPlayer || opponentType == .human;
    List<Move> moves = canMove
        ? game!.generateLegalMoves()
        : game!.generatePremoves();
    BoardState board = game!.boardState(state.board.orientation);
    PlayState playState = game!.gameOver
        ? .finished
        : (canMove ? .ourTurn : .theirTurn);
    emit(
      GameState(
        state: playState,
        thinking: thinking,
        variant: game!.variant,
        board: board,
        moves: moves,
        hands: game!.handSymbols,
        history: game!.history.map((e) => e.move).nonNulls.toList(),
        result: game!.result,
      ),
    );
  }

  void startGame(
    bishop.Variant variant, {
    String? fen,
    Colour? humanPlayer,
    OpponentType? opponentType,
  }) {
    game = bishop.Game(variant: variant, fen: fen);
    engine = bishop.Engine(game: game!);
    if (humanPlayer != null) this.humanPlayer = humanPlayer;
    if (opponentType != null) this.opponentType = opponentType;
    emitState();
    if (humanPlayer == .black) {
      flipBoard();
    }
    if (game!.turn != humanPlayer) {
      opponentMove();
    }
  }

  void makeMove(Move move) {
    if (game == null) return;
    if (!game!.makeMove(move)) {
      print('move $move not found');
    } else {
      emitState();
      opponentMove();
    }
  }

  void randomMove() {
    if (game == null || game!.gameOver) return;
    game!.makeRandomMove();
    emitState();
  }

  Future<void> opponentMove() async {
    if (opponentType == OpponentType.ai) {
      return engineMove();
    }
    if (opponentType == OpponentType.randomMover) {
      return randomMove();
    }
  }

  Future<void> engineMove() async {
    emitState(true);
    await Future.delayed(const Duration(milliseconds: 250));
    //bishop.EngineResult result = await engine!.search();
    bishop.EngineResult result = await compute(engineSearch, game!);
    if (result.hasMove) {
      // print('Best Move: ${formatResult(result)}');
      game!.makeMove(result.move!);
      emitState();
    }
  }

  void resign() {
    if (game == null) return;
    emit(state.copyWith(state: PlayState.finished));
  }

  String formatResult(bishop.EngineResult res) {
    if (game == null) return 'No Game';
    if (!res.hasMove) return 'No Move';
    String san = game!.toSan(res.move!);
    return '$san (${res.eval}) [depth ${res.depth}]';
  }

  void flipBoard() => emit(state.flipped());
}

Future<bishop.EngineResult> engineSearch(bishop.Game game) async {
  return await bishop.Engine(game: game)
      .search(timeLimit: 1000, timeBuffer: 500);
}

class const GameState({
  required final PlayState state,
  required final BuiltVariant variant,
  required final BoardState board,
  required final List<Move> moves,
  final List<List<String>> hands = const [[], []],
  final bool thinking = false,
  final List<Move> history = const [],
  final bishop.GameResult? result,
}) extends Equatable {
  BoardSize get size => variant.boardSize;
  bool get canMove => state == .ourTurn;

  factory initial() => GameState(
    state: .observing,
    variant: BuiltVariant.fromData(Variant.standard()),
    board: .empty(),
    moves: const [],
  );

  GameState copyWith({
    PlayState? state,
    BuiltVariant? variant,
    BoardState? board,
    List<Move>? moves,
    List<List<String>>? hands,
    bool? thinking,
    List<Move>? history,
    bishop.GameResult? result,
  }) {
    return GameState(
      state: state ?? this.state,
      variant: variant ?? this.variant,
      board: board ?? this.board,
      moves: moves ?? this.moves,
      hands: hands ?? this.hands,
      thinking: thinking ?? this.thinking,
      history: history ?? this.history,
      result: result ?? this.result,
    );
  }

  GameState flipped() => copyWith(board: board.flipped());

  @override
  List<Object?> get props => [
    state,
    variant,
    board,
    moves,
    hands,
    thinking,
    result,
  ];
  @override
  bool get stringify => true;
}
