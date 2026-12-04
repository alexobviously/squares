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
    BoardSize size = game!.size;

    bool canMove =
        game!.turn == humanPlayer || opponentType == .human;
    List<bishop.Move> bishopMoves =
        canMove ? game!.generateLegalMoves() : game!.generatePremoves();
    List<BoardMove> moves =
        bishopMoves.map((m) => game!.squaresMove(m)).toList();
    BoardState board = game!.boardState(state.board.orientation);
    PlayState playState = game!.gameOver
        ? .finished
        : (canMove ? .ourTurn : .theirTurn);
    emit(
      GameState(
        state: playState,
        thinking: thinking,
        size: size,
        board: board,
        moves: moves,
        hands: game!.handSymbols,
        history: game!.squaresHistory,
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

  void makeMove(BoardMove move) {
    if (game == null) return;
    if (!game!.makeSquaresMove(move)) {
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
  required final BoardSize size,
  required final BoardState board,
  required final List<BoardMove> moves,
  final List<List<String>> hands = const [[], []],
  final bool thinking = false,
  final List<BoardMove> history = const [],
  final bishop.GameResult? result,
}) extends Equatable {
  bool get canMove => state == .ourTurn;

  factory initial() => GameState(
        state: .observing,
        size: .standard,
        board: .empty(),
        moves: const [],
      );

  GameState copyWith({
    PlayState? state,
    BoardSize? size,
    BoardState? board,
    List<BoardMove>? moves,
    List<List<String>>? hands,
    bool? thinking,
    List<BoardMove>? history,
    bishop.GameResult? result,
  }) {
    return GameState(
      state: state ?? this.state,
      size: size ?? this.size,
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
  List<Object?> get props =>
      [state, size, board, moves, hands, thinking, result];
  @override
  bool get stringify => true;
}
