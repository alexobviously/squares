import 'dart:math';

import 'package:squares_complex/board_editor_view.dart';
import 'package:squares_complex/game_config.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bishop/bishop.dart' as bishop;
import 'package:squares/squares.dart';

class const GameCreator({
  super.key,
  required final PieceSet pieceSet,
  required final Function(GameConfig) onCreate,
}) extends StatefulWidget {
  @override
  State<GameCreator> createState() => _GameCreatorState();
}

class _GameCreatorState extends State<GameCreator> {
  List<bishop.Variant> variants = [
    bishop.Variant.standard(),
    bishop.Variant.chess960(),
    bishop.Variant.mini(),
    bishop.Variant.micro(),
    bishop.Variant.nano(),
    bishop.Variant.grand(),
    bishop.Variant.capablanca(),
    bishop.Variant.crazyhouse(),
    bishop.Variant.seirawan(),
    bishop.Xiangqi.variant(),
    bishop.Xiangqi.mini(),
    bishop.Variant.atomic(),
    bishop.Variant.kingOfTheHill(),
    bishop.Variant.horde(),
    bishop.MiscVariants.dart(),
    bishop.OtherGames.jesonMor(),
    bishop.CommonVariants.antichess(),
    bishop.MiscVariants.legan(),
    bishop.OtherGames.joust(),
    bishop.ShapeVariants.troitzky(),
  ];

  List<DropdownMenuItem<int>> get _variantDropdownItems {
    List<DropdownMenuItem<int>> items = [];
    variants.asMap().forEach(
      (k, v) => items.add(DropdownMenuItem(value: k, child: Text(v.name))),
    );
    return items;
  }

  static int variant = 0;
  void _setVariant(int? v) => setState(() => variant = v ?? variant);

  // 0 - white, 1 - random, 2 - black
  static int colour = 1;
  void _changeColour(int c) => setState(() => colour = c);

  static OpponentType opponentType = OpponentType.ai;
  void _changeOpponent(OpponentType type) =>
      setState(() => opponentType = type);

  void _create() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      Colour humanColour = colour == 0
          ? .white
          : colour == 2
          ? .black
          : Colour(Random().nextInt(2));
      if (fen?.isEmpty ?? false) fen = null;
      final config = GameConfig(
        variant: variants[variant],
        humanPlayer: humanColour,
        opponentType: opponentType,
        fen: fen,
      );
      widget.onCreate(config);
    }
  }

  final _formKey = GlobalKey<FormState>();

  static String? fen;
  final TextEditingController _fenController = TextEditingController(text: fen);

  bool _validateFen(String fen, bishop.Variant? variant) {
    variant ??= bishop.Variant.standard();
    return bishop.validateFen(variant: variant, fen: fen);
  }

  void _clearFen() {
    _fenController.clear();
    setState(() => fen = null);
  }

  Future<void> _goToBoardEditor() async {
    if (_formKey.currentState!.validate()) {
      String? fen = await Navigator.of(context).push<String?>(
        MaterialPageRoute(
          builder: (context) => BoardEditorView(
            variant: variants[variant],
            initialFen: _fenController.text.isNotEmpty
                ? _fenController.text
                : null,
          ),
        ),
      );
      if (fen != null) {
        setState(() {
          _fenController.text = fen;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          Container(height: 32),
          Text(
            'Game Setup',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Divider(),
          DropdownButton<int>(
            value: variant,
            items: _variantDropdownItems,
            onChanged: _setVariant,
          ),
          ToggleButtons(
            children: [
              SizedBox(
                width: 32,
                height: 32,
                child: FittedBox(child: widget.pieceSet.piece(context, 'K')),
              ),
              const Icon(
                Icons.help_outline,
                size: 30,
              ),
              SizedBox(
                width: 32,
                height: 32,
                child: FittedBox(child: widget.pieceSet.piece(context, 'k')),
              ),
            ],
            isSelected: [colour == 0, colour == 1, colour == 2],
            onPressed: _changeColour,
          ),
          DropdownButton<OpponentType>(
            value: opponentType,
            items: OpponentType.values
                .map((e) => DropdownMenuItem(value: e, child: Text(e.title)))
                .toList(),
            onChanged: (v) => _changeOpponent(v ?? OpponentType.ai),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextFormField(
              controller: _fenController,
              decoration: InputDecoration(
                icon: const Icon(Icons.grid_on),
                hintText: 'Leave blank for default position',
                labelText: 'Start position (FEN)',
                suffixIcon: _fenController.text.isNotEmpty
                    ? IconButton(
                        onPressed: _clearFen,
                        icon: const Icon(Icons.clear),
                      )
                    : null,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return null;
                }
                if (!_validateFen(value, variants[variant])) {
                  return 'Invalid FEN';
                }
                return null;
              },
              onSaved: (value) => fen = value,
            ),
          ),
          ElevatedButton(
            onPressed: _goToBoardEditor,
            child: const Text('Board Editor'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _create,
            child: const Text('Create Game'),
          ),
        ],
      ),
    );
  }
}
