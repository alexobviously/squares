import 'package:dots_indicator/dots_indicator.dart';
import 'package:squares_complex/app_bar.dart';
import 'package:squares_complex/game_config.dart';
import 'package:squares_complex/game_creator.dart';
import 'package:squares_complex/game_fullscreen.dart';
import 'package:squares_complex/game_manager.dart';
import 'package:squares_complex/game_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class const HomeView({super.key}) extends StatefulWidget {
  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  late PageController _pageController;
  double _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(
      viewportFraction: 0.8,
      keepPage: true,
      initialPage: 0,
    )..addListener(_pageChanged);
  }

  void _pageChanged() {
    setState(() => _page = _pageController.page!);
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
  }

  void _onCreateGame(GameConfig config) =>
      BlocProvider.of<GameManager>(context).createGame(config);

  @override
  Widget build(BuildContext context) {
    final cubit = BlocProvider.of<GameManager>(context);
    return Scaffold(
      appBar: const MyAppBar(),
      body: BlocBuilder<GameManager, GameManagerState>(
        builder: (context, state) {
          final games = state.games;
          return Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    width: MediaQuery.of(context).size.width,
                    height: MediaQuery.of(context).size.height * 0.8,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: games.length + 1,
                      itemBuilder: (context, i) {
                        if (i == games.length) {
                          return Card(
                            child: GameCreator(
                              key: const ValueKey('creator'),
                              pieceSet: state.pieceSet,
                              onCreate: _onCreateGame,
                            ),
                          );
                        } else {
                          final page = GamePage(
                            game: games[i],
                            theme: state.theme,
                            pieceSet: state.pieceSet,
                            xiangqiPieceSet: state.xiangqiPieceSet,
                            markerTheme: state.markerTheme,
                          );
                          return Card(
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.close),
                                        onPressed: () => cubit.removeGame(i),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.open_in_full),
                                        onPressed: () =>
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    GameFullscreen(page),
                                              ),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(child: page),
                              ],
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  DotsIndicator(
                    dotsCount: games.length + 1,
                    position: _page,
                    onTap: (x) => _pageController.animateToPage(
                      x.round(),
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInQuad,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
