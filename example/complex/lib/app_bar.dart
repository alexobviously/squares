import 'package:squares_complex/game_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class const MyAppBar({super.key})
    extends StatelessWidget
    implements PreferredSizeWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = BlocProvider.of<GameManager>(context);
    return BlocBuilder<GameManager, GameManagerState>(
      builder: (context, state) {
        return AppBar(
          title: GestureDetector(
            onTap: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Squares'),
          ),
          actions: [
            IconButton(
              onPressed: () => cubit.nextTheme(),
              icon: const Icon(Icons.palette),
            ),
            IconButton(
              onPressed: () => cubit.nextHighlightTheme(),
              icon: const Icon(Icons.adjust),
            ),
            DropdownButton<int>(
              value: state.pieceSetIndex,
              items: const [
                DropdownMenuItem(
                  child: Text('Merida'),
                  value: 0,
                ),
                DropdownMenuItem(
                  child: Text('Letters'),
                  value: 1,
                ),
                DropdownMenuItem(
                  child: Text('Emojis'),
                  value: 2,
                ),
                DropdownMenuItem(
                  child: Text('Kaneo (SVG)'),
                  value: 3,
                ),
              ],
              onChanged: (x) => cubit.changePieceSet(x),
            ),
          ],
        );
      },
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(56.0);
}
