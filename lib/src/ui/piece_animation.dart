import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:squares/squares.dart';

/// Builder signature for [CustomPieceAnimation].
typedef PieceAnimationBuilder = Widget Function(
  BuildContext context,
  Animation<double> progress,
  Widget child,
  PieceAnimationContext info,
);

/// Factory for a sliding piece animation in [PieceAnimation.diff].
typedef SlideAnimationFactory = PieceAnimation Function(
  int from,
  int to,
  String piece,
);

/// Factory for an appearing or disappearing piece animation in
/// [PieceAnimation.diff].
typedef SquareAnimationFactory = PieceAnimation Function(
  int square,
  String piece,
);

/// Geometry and default timing passed to [PieceAnimation.build].
class const PieceAnimationContext({
  /// Dimensions of the board.
  required final BoardSize size,

  /// Current board orientation.
  required final Colour orientation,

  /// Pixel size of a single square.
  required final double squareSize,

  /// Default duration configured on [BoardPieces] / [BoardWidget].
  required final Duration defaultDuration,

  /// Default curve configured on [BoardPieces] / [BoardWidget].
  required final Curve defaultCurve,
});

/// Base class for piece animations rendered by [BoardPieces].
///
/// Subclass this — or use [CustomPieceAnimation] for an inline builder — to
/// implement custom animations for variant moves, captures, drops, or special
/// effects.
///
/// When [piece] is null, the animation wraps the live piece currently occupying
/// [square]. When [piece] is non-null, [BoardPieces] mounts a transient overlay
/// widget for that departed piece (e.g. a captured or exploded piece) and
/// removes it automatically once the animation completes.
abstract class const PieceAnimation({
  /// Dense square index this animation is anchored to.
  required final int square,

  /// Optional piece symbol for a departed piece that is no longer present on
  /// [BoardState.board] (such as a captured or exploded piece).
  final String? piece,

  /// Optional duration override for this animation.
  final Duration? duration,

  /// Optional curve override for this animation.
  final Curve? curve,
}) {
  /// Whether this animation renders a transient departed piece rather than
  /// wrapping a live piece currently on the board.
  bool get isTransient => piece != null;

  /// Effective duration for this animation given [defaultDuration].
  Duration effectiveDuration(Duration defaultDuration) =>
      duration ?? defaultDuration;

  /// Effective curve for this animation given [defaultCurve].
  Curve effectiveCurve(Curve defaultCurve) => curve ?? defaultCurve;

  /// Builds the animated widget for [child], driven by [progress] (`0.0 -> 1.0`).
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  );

  /// Computes a list of [PieceAnimation]s that transitions [from] into [to]
  /// without needing a move object — useful for undos, PGN scrubbing, puzzle
  /// transitions, and arbitrary board setup changes.
  ///
  /// Vanished and newly-appeared squares sharing the same piece symbol are
  /// greedily paired by shortest distance into [SlideAnimation]s (customisable
  /// via [onSlide]). Leftover vanished pieces become [FadeOutAnimation]s
  /// ([onRemove]) and leftover appeared pieces become [DropAnimation]s
  /// ([onAppear]).
  static List<PieceAnimation> diff(
    List<String> from,
    List<String> to, {
    BoardSize size = .standard,
    SlideAnimationFactory? onSlide,
    SquareAnimationFactory? onAppear,
    SquareAnimationFactory? onRemove,
  }) {
    final len = math.min(from.length, to.length);
    final vanished = <String, List<int>>{};
    final appeared = <String, List<int>>{};

    for (int sq = 0; sq < len; sq++) {
      final a = from[sq];
      final b = to[sq];
      if (a == b) continue;
      if (a.isNotEmpty) (vanished[a] ??= []).add(sq);
      if (b.isNotEmpty) (appeared[b] ??= []).add(sq);
    }

    final animations = <PieceAnimation>[];
    final symbols = {...vanished.keys, ...appeared.keys};

    for (final sym in symbols) {
      final fromSquares = [...?vanished[sym]];
      final toSquares = [...?appeared[sym]];

      // Greedily pair closest (fromSq, toSq) squares for the same piece symbol.
      while (fromSquares.isNotEmpty && toSquares.isNotEmpty) {
        int bestFromIdx = 0;
        int bestToIdx = 0;
        int bestDistSq = 1 << 30;
        for (int i = 0; i < fromSquares.length; i++) {
          for (int j = 0; j < toSquares.length; j++) {
            final dr = size.rankDiff(fromSquares[i], toSquares[j]);
            final df = size.fileDiff(fromSquares[i], toSquares[j]);
            final distSq = dr * dr + df * df;
            if (distSq < bestDistSq) {
              bestDistSq = distSq;
              bestFromIdx = i;
              bestToIdx = j;
            }
          }
        }
        final fromSq = fromSquares.removeAt(bestFromIdx);
        final toSq = toSquares.removeAt(bestToIdx);
        animations.add(
          onSlide?.call(fromSq, toSq, sym) ??
              SlideAnimation(from: fromSq, to: toSq),
        );
      }

      for (final sq in fromSquares) {
        animations.add(
          onRemove?.call(sq, sym) ?? FadeOutAnimation(square: sq, piece: sym),
        );
      }
      for (final sq in toSquares) {
        animations.add(
          onAppear?.call(sq, sym) ?? DropAnimation(square: sq),
        );
      }
    }

    return animations;
  }
}

/// Slides the piece at [to] from [from] across the board.
class const SlideAnimation({
  /// Dense origin square index.
  required final int from,

  /// Dense destination square index.
  required final int to,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  this : super(square: to);

  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) {
    final orientation = info.orientation == .white ? 1.0 : -1.0;
    final dx = -info.size.fileDiff(from, to).toDouble() * orientation;
    final dy = info.size.rankDiff(from, to).toDouble() * orientation;
    final offsetAnimation = Tween<Offset>(
      begin: Offset(dx, dy),
      end: .zero,
    ).animate(progress);
    return SlideTransition(
      position: offsetAnimation,
      child: child,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlideAnimation &&
          from == other.from &&
          to == other.to &&
          duration == other.duration &&
          curve == other.curve;

  @override
  int get hashCode => Object.hash(runtimeType, from, to, duration, curve);
}

/// Fades and subtly scales in a newly dropped or gated piece at [square].
class const DropAnimation({
  required super.square,

  /// Initial scale factor at the start of the drop.
  final double startScale = 0.4,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  @override
  Curve effectiveCurve(Curve defaultCurve) => curve ?? Curves.easeOutBack;

  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) {
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final t = progress.value;
        final scale = startScale + (1.0 - startScale) * t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DropAnimation &&
          square == other.square &&
          startScale == other.startScale &&
          duration == other.duration &&
          curve == other.curve;

  @override
  int get hashCode =>
      Object.hash(runtimeType, square, startScale, duration, curve);
}

/// Fades out a departed [piece] at [square] (e.g. a captured or en passant
/// victim).
class const FadeOutAnimation({
  required super.square,
  required String super.piece,

  /// Final scale factor at the end of the fade.
  final double endScale = 0.85,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  @override
  Curve effectiveCurve(Curve defaultCurve) => curve ?? Curves.easeOut;

  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) {
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final t = progress.value.clamp(0.0, 1.0);
        final scale = 1.0 + (endScale - 1.0) * t;
        return Opacity(
          opacity: 1.0 - t,
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FadeOutAnimation &&
          square == other.square &&
          piece == other.piece &&
          endScale == other.endScale &&
          duration == other.duration &&
          curve == other.curve;

  @override
  int get hashCode =>
      Object.hash(runtimeType, square, piece, endScale, duration, curve);
}

/// Shatters a departed [piece] at [square] into irregular flying polygon shards
/// (e.g. for Atomic chess explosions).
///
/// Works with any [PieceSet] (SVGs, images, text, custom widgets) by clipping
/// the piece into a partition of radial shards that fly outward with velocity,
/// gravity, spin, scale-down, and fade-out.
class const ExplodeAnimation({
  required super.square,
  required String super.piece,

  /// Number of shards to break the piece into.
  final int shards = 7,

  /// Outward travel distance in multiples of a square's width.
  final double spread = 1.6,

  /// Downward gravity acceleration in multiples of a square's height.
  final double gravity = 0.9,

  /// Maximum shard spin in radians over the animation.
  final double spin = 2.6,

  /// Optional deterministic RNG seed. Defaults to a seed derived from [square]
  /// and [piece] so rebuilds remain stable.
  final int? seed,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  static const Duration defaultExplodeDuration = Duration(milliseconds: 420);

  @override
  Duration effectiveDuration(Duration defaultDuration) =>
      duration ?? defaultExplodeDuration;

  @override
  Curve effectiveCurve(Curve defaultCurve) => curve ?? Curves.easeOutCubic;

  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) {
    final effectiveSeed = seed ?? (square * 31 + piece.hashCode);
    final shardData = _generateShards(shards.clamp(3, 16), effectiveSeed);
    final sq = info.squareSize;

    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final t = progress.value.clamp(0.0, 1.0);
        final opacity = (1.0 - t * t).clamp(0.0, 1.0);
        if (opacity <= 0) return const SizedBox.shrink();

        return Stack(
          clipBehavior: .none,
          children: [
            for (final shard in shardData)
              _buildShard(shard, t, opacity, sq, child),
          ],
        );
      },
    );
  }

  Widget _buildShard(
    _ExplodeShard shard,
    double t,
    double opacity,
    double sq,
    Widget child,
  ) {
    final dx = shard.vx * spread * sq * t;
    final dy = shard.vy * spread * sq * t + 0.5 * gravity * sq * t * t;
    final angle = shard.spinVelocity * spin * t;
    final scale = (1.0 - 0.55 * t).clamp(0.0, 1.0);

    // Pivot rotation and scaling around the shard's own centroid.
    final pivotX = shard.centroid.dx * sq;
    final pivotY = shard.centroid.dy * sq;
    final matrix = Matrix4.identity()
      ..translateByDouble(dx + pivotX, dy + pivotY, 0, 1)
      ..rotateZ(angle)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-pivotX, -pivotY, 0, 1);

    return Opacity(
      opacity: opacity,
      child: Transform(
        transform: matrix,
        child: ClipPath(
          clipper: _ShardClipper(shard.polygon),
          child: child,
        ),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExplodeAnimation &&
          square == other.square &&
          piece == other.piece &&
          shards == other.shards &&
          spread == other.spread &&
          gravity == other.gravity &&
          spin == other.spin &&
          seed == other.seed &&
          duration == other.duration &&
          curve == other.curve;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    square,
    piece,
    shards,
    spread,
    gravity,
    spin,
    seed,
    duration,
    curve,
  );
}

/// Inline custom [PieceAnimation] driven by a user-supplied [builder].
///
/// Works for both live pieces (`piece == null`) and transient departed pieces
/// (`piece != null`).
class const CustomPieceAnimation({
  required super.square,
  super.piece,
  required final PieceAnimationBuilder builder,
  super.duration,
  super.curve,
}) extends PieceAnimation {
  @override
  Widget build(
    BuildContext context,
    Animation<double> progress,
    Widget child,
    PieceAnimationContext info,
  ) => builder(context, progress, child, info);
}

class const _ExplodeShard({
  required final List<Offset> polygon,
  required final Offset centroid,
  required final double vx,
  required final double vy,
  required final double spinVelocity,
});

class _ShardClipper(final List<Offset> polygon) extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    if (polygon.isEmpty) return path;
    path.moveTo(polygon[0].dx * size.width, polygon[0].dy * size.height);
    for (int i = 1; i < polygon.length; i++) {
      path.lineTo(polygon[i].dx * size.width, polygon[i].dy * size.height);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _ShardClipper oldClipper) => false;
}

/// Partitions the unit square `[0..1] x [0..1]` into [count] irregular radial
/// polygons around a slightly jittered centre so that at `t = 0` the piece is
/// intact and then cracks apart into flying shards.
List<_ExplodeShard> _generateShards(int count, int seed) {
  final rng = math.Random(seed);
  final cx = 0.5 + (rng.nextDouble() - 0.5) * 0.22;
  final cy = 0.5 + (rng.nextDouble() - 0.5) * 0.22;
  final center = Offset(cx, cy);

  final step = (2 * math.pi) / count;
  final baseOffset = rng.nextDouble() * 2 * math.pi;
  final angles = List<double>.generate(count, (i) {
    final jitter = (rng.nextDouble() - 0.5) * step * 0.45;
    return baseOffset + i * step + jitter;
  });

  // Precompute unit-square boundary hit point and perimeter parameter `p in [0, 4)`
  // for each ray so we can cleanly include any unit-square corners between rays.
  final hits = [for (final a in angles) _rayToUnitSquare(center, a)];
  const corners = [
    (1.0, Offset(1, 0)),
    (2.0, Offset(1, 1)),
    (3.0, Offset(0, 1)),
    (4.0, Offset(0, 0)),
  ];

  final shards = <_ExplodeShard>[];
  for (int i = 0; i < count; i++) {
    final next = (i + 1) % count;
    final h1 = hits[i];
    final h2 = hits[next];

    final poly = <Offset>[center, h1.point];
    // Walk unit-square corners strictly between perimeter params h1.param and h2.param.
    double p1 = h1.param;
    double p2 = h2.param;
    if (p2 <= p1) p2 += 4.0;
    for (int wrap = 0; wrap <= 4; wrap += 4) {
      for (final (cp, pt) in corners) {
        final c = cp + wrap;
        if (c > p1 && c < p2) {
          poly.add(pt);
        }
      }
    }
    poly.add(h2.point);

    double sumX = 0;
    double sumY = 0;
    for (final pt in poly) {
      sumX += pt.dx;
      sumY += pt.dy;
    }
    final centroid = Offset(sumX / poly.length, sumY / poly.length);

    final dir = centroid - center;
    final norm = dir.distance > 1e-4 ? dir / dir.distance : const Offset(1, 0);
    final speed = 0.65 + rng.nextDouble() * 0.75;
    final spinDir = rng.nextBool() ? 1.0 : -1.0;
    final spinMag = 0.45 + rng.nextDouble() * 0.9;

    shards.add(
      _ExplodeShard(
        polygon: poly,
        centroid: centroid,
        vx: norm.dx * speed,
        vy:
            norm.dy * speed -
            0.15, // slight upward pop before gravity pulls down
        spinVelocity: spinDir * spinMag,
      ),
    );
  }
  return shards;
}

/// Intersects a ray from [origin] at [angle] with the boundary of `[0..1]^2`,
/// returning the hit point and a clockwise perimeter parameter in `[0, 4)`:
/// top edge `[0, 1)`, right `[1, 2)`, bottom `[2, 3)`, left `[3, 4)`.
({Offset point, double param}) _rayToUnitSquare(Offset origin, double angle) {
  final dx = math.cos(angle);
  final dy = math.sin(angle);
  double tMin = double.infinity;

  if (dx > 1e-9) {
    final t = (1.0 - origin.dx) / dx;
    if (t > 0 && t < tMin) tMin = t;
  } else if (dx < -1e-9) {
    final t = (0.0 - origin.dx) / dx;
    if (t > 0 && t < tMin) tMin = t;
  }
  if (dy > 1e-9) {
    final t = (1.0 - origin.dy) / dy;
    if (t > 0 && t < tMin) tMin = t;
  } else if (dy < -1e-9) {
    final t = (0.0 - origin.dy) / dy;
    if (t > 0 && t < tMin) tMin = t;
  }

  final x = (origin.dx + dx * tMin).clamp(0.0, 1.0);
  final y = (origin.dy + dy * tMin).clamp(0.0, 1.0);

  // Compute clockwise perimeter parameter around [0..1]^2 starting at (0, 0).
  final double param;
  if (y <= 1e-6) {
    param = x; // top edge: (0,0) -> (1,0)
  } else if (x >= 1.0 - 1e-6) {
    param = 1.0 + y; // right edge: (1,0) -> (1,1)
  } else if (y >= 1.0 - 1e-6) {
    param = 2.0 + (1.0 - x); // bottom edge: (1,1) -> (0,1)
  } else {
    param = 3.0 + (1.0 - y); // left edge: (0,1) -> (0,0)
  }

  return (point: Offset(x, y), param: param);
}
