import 'package:bloc/bloc.dart';
import 'package:squares_complex/game_config.dart';
import 'package:squares_complex/game_controller.dart';
import 'package:squares_complex/svg_piece_set.dart';
import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

class GameManager() extends Cubit<GameManagerState> {
  this : super(.initial());

  static PieceSet emojiPieceSet = PieceSet.text(
    strings: {
      //
      'P': '😂', 'p': '😢', 'N': '💯', 'n': '🐴',
      'B': '🍆', 'b': '🙏', 'R': '🏰', 'r': '🏯',
      'Q': '🍑', 'q': '👸', 'K': '👑', 'k': '🤴',
      'C': '☁️', 'c': '🐓', 'A': '🌪', 'a': '🐈',
    },
  );

  int pieceSetIndex = 0;
  List<PieceSet> pieceSets = [
    PieceSet.merida(),
    PieceSet.letters(
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontStyle: FontStyle.italic,
      ),
    ),
    emojiPieceSet,
    svgPieceSet(folder: 'assets/kaneo/', symbols: PieceSet.extendedSymbols),
  ];
  List<PieceSet> xiangqiPieceSets = [
    PieceSet.xiangqi(),
    PieceSet.xiangqiIcons()
  ];
  int themeIndex = 0;
  List<BoardTheme> themes = [
    BoardTheme.brown,
    BoardTheme.blueGrey,
    BoardTheme.pink,
    BoardTheme.dart,
  ];
  int highlightThemeIndex = 0;
  List<MarkerTheme> highlightThemes = [
    MarkerTheme.basic,
    MarkerTheme.square,
  ];

  void createGame(GameConfig config) {
    GameController gc = GameController();
    gc.startGame(
      config.variant,
      humanPlayer: config.humanPlayer,
      opponentType: config.opponentType,
      fen: config.fen,
    );
    List<GameController> games = List.from(state.games);
    games.add(gc);
    emit(state.copyWith(games: games));
  }

  void removeGame(int index) {
    if (index >= 0 && index < state.games.length) {
      List<GameController> games = List.from(state.games);
      games.removeAt(index);
      emit(state.copyWith(games: games));
    }
  }

  void changePieceSet(int? index) {
    if (index == null) return;
    pieceSetIndex = index;
    emit(
      state.copyWith(
        pieceSet: pieceSets[index],
        xiangqiPieceSet: xiangqiPieceSets[index % xiangqiPieceSets.length],
        pieceSetIndex: pieceSetIndex,
      ),
    );
  }

  void changeTheme(int? index) {
    if (index == null) return;
    themeIndex = index;
    emit(state.copyWith(theme: themes[index]));
  }

  void nextTheme() => changeTheme((themeIndex + 1) % themes.length);

  void changeHighlightTheme(int? index) {
    if (index == null) return;
    highlightThemeIndex = index;
    emit(state.copyWith(markerTheme: highlightThemes[index]));
  }

  void nextHighlightTheme() =>
      changeHighlightTheme((highlightThemeIndex + 1) % highlightThemes.length);
}

class const GameManagerState({
  required final List<GameController> games,
  required final int pieceSetIndex,
  required final PieceSet pieceSet,
  required final PieceSet xiangqiPieceSet,
  required final BoardTheme theme,
  required final MarkerTheme markerTheme,
}) {
  factory initial() => GameManagerState(
        games: [],
        pieceSetIndex: 0,
        pieceSet: .merida(),
        xiangqiPieceSet: .xiangqi(),
        theme: .brown,
        markerTheme: .basic,
      );

  GameManagerState copyWith({
    List<GameController>? games,
    int? pieceSetIndex,
    PieceSet? pieceSet,
    PieceSet? xiangqiPieceSet,
    BoardTheme? theme,
    MarkerTheme? markerTheme,
  }) =>
      GameManagerState(
        games: games ?? this.games,
        pieceSetIndex: pieceSetIndex ?? this.pieceSetIndex,
        pieceSet: pieceSet ?? this.pieceSet,
        xiangqiPieceSet: xiangqiPieceSet ?? this.xiangqiPieceSet,
        theme: theme ?? this.theme,
        markerTheme: markerTheme ?? this.markerTheme,
      );
}
