import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:squares_complex/app_bar.dart';
import 'package:squares_complex/game_manager.dart';
import 'package:squares_complex/game_page.dart';
import 'package:material_ui/material_ui.dart';

class const GameFullscreen(
  final GamePage gamePage, {
  super.key,
}) extends StatelessWidget {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MyAppBar(),
      body: BlocBuilder<GameManager, GameManagerState>(
        builder: (context, state) {
          return GamePage(
            game: gamePage.game,
            pieceSet: state.pieceSet,
            xiangqiPieceSet: state.xiangqiPieceSet,
            theme: state.theme,
            markerTheme: state.markerTheme,
          );
        },
      ),
    );
  }
}
