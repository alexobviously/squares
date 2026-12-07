<p align="center">
<img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/banner.png" height="100" alt="Squares" />
</p>

### A flexible chessboard widget for Flutter.

Squares is a chessboard like you've never seen before. Or more accurately, it is a chessboard very much like the ones you have seen before, but one that can do a pretty wide variety of things — from standard chess to Crazyhouse, Atomic, Seirawan, King of the Hill, Xiangqi, and so on.

Squares integrates directly with [Bishop](https://pub.dev/packages/bishop) (`^2.0.1`) for game logic and variant definitions — the old `square_bishop` package is no longer needed and its functionality is now built straight into `squares`. See the migration guide below if you're coming from v1.

There are two examples:
- [Simple example](https://github.com/alexobviously/squares/blob/main/example/simple/lib/main.dart) — a playable game against a random mover in ~120 lines.
- [Complex example](https://github.com/alexobviously/squares/tree/main/example/complex) — multi-game setup, board editor, themes, piece sets, hands, region overlays, and AI opponents.

---

### Quick Start

<details>
<summary>Quick Start Example</summary>

```dart
import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

class ChessBoardExample extends StatefulWidget {
  const ChessBoardExample({super.key});

  @override
  State<ChessBoardExample> createState() => _ChessBoardExampleState();
}

class _ChessBoardExampleState extends State<ChessBoardExample> {
  final bishop.Game _game = bishop.Game(variant: .standard());
  late SquaresState _state = _game.squaresState(.white);

  void _onMove(Move move) {
    if (_game.makeMove(move)) {
      setState(() => _state = _game.squaresState(.white));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BoardController(
      state: _state.board,
      playState: _state.state,
      variant: _state.variant,
      pieceSet: PieceSet.merida(),
      theme: .brown,
      moves: _state.moves,
      onMove: _onMove,
      onPremove: _onMove,
      markerTheme: MarkerTheme(
        empty: MarkerTheme.dot,
        piece: MarkerTheme.corners(),
      ),
    );
  }
}
```

</details>

If you want full control over interaction and state yourself, use the lower-level `BoardWidget` directly instead of `BoardController`.

---

### Features

- **Direct Bishop 2.0 integration:** `game.squaresState(player)`, `game.boardState()`, `SquaresState`, and `buildSquaresState()` are built in, using Bishop's `BoardSize`, `BuiltVariant`, `Colour`, `Move`, `Region`, and `GameResult` directly.
- **Highlighting:** previous moves, legal destinations, selection, premoves, and check/checkmate (rendered in a single `CustomPaint` layer with smooth cross-fade transitions).
- **Board themes**
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/themes.gif" width="300"/>

- **Marker themes**
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/highlight_themes.gif" width="300"/>

- **Multi-piece & custom animations:** built-in `SlideAnimation`, `DropAnimation`, `FadeOutAnimation`, shattering `ExplodeAnimation` (Atomic chess), and `CustomPieceAnimation` (or subclass `PieceAnimation`). Automatically animates castling, en passant, drops, gating, and Atomic explosions from Bishop, plus `PieceAnimation.diff` / `BoardState.animatedFrom` / `animateDiff` for undos and arbitrary position transitions.
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/animations.gif" width="300"/>

- **Premoves:** queued premoves resolve against current legal moves inside `BoardController` and survive board orientation flips.
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/premoves.gif" width="300"/>

- **Arbitrary board sizes and pieces:**
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/nano.gif" width="300px"/>
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/capablanca.gif" width="300px"/>
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/grand.gif" width="300px"/>
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/xiangqi.gif" width="300px"/>

- **Customisable piece promotion & gating:**
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/promotion.gif" width="300"/>

- **Flexible piece sets:** any widget works — image assets, SVGs, text, or emojis (`PieceSet.merida()`, `PieceSet.xiangqi()`, `PieceSet.letters()`, `PieceSet.text(...)`, `PieceSet.fromImageAssets(...)`).
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/piecesets.gif" width="300"/>

- **Hands & drops (Crazyhouse, Seirawan):**
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/crazyhouse.gif" width="300"/>

- **Board shapes, blockers, region highlighting:** support for custom board shapes like Troitzky or Omega chess, including dynamic blockers in game (use `*` symbols in the FEN). Also highlighting `BoardRegion`s with `RegionOverlay`.
  <br>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/troitzky.gif" width="300px"/>
  <img src="https://raw.githubusercontent.com/alexobviously/squares/main/images/joust.gif" width="300px"/>

---

### Migrating from 1.x to 2.0

- **Remove `square_bishop`:** `SquaresState`, `SquaresGameExtensions`, and `buildSquaresState` are now exported directly from `package:squares/squares.dart`.
- **Renamed widgets:** `Board` → `BoardWidget`, `Piece` → `PieceWidget`, `Hand` → `HandWidget`.
- **Bishop types directly:** `BoardController` and `SquaresState` now take Bishop's `Move`, `BuiltVariant`, `BoardSize`, and `Colour` instead of `squares`'s old duplicate `Move` / `BoardSize` / `int` colour constants (`Squares.white`, `Squares.black`).
- **Animations:** `MoveAnimation` is replaced by `PieceAnimation` (`SlideAnimation`, `DropAnimation`, `FadeOutAnimation`, `ExplodeAnimation`, `CustomPieceAnimation`) via `BoardState.animations`.
- **SDK:** requires Dart `^3.14.0` and Flutter `>=3.50.0`.