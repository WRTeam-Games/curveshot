import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/widgets/neon_title.dart';
import 'package:curveshot/wrteam_intro/studio_intro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The game's own title card, shown right after the WRTeam Games intro.
///
/// A neon trail sweeps in on a curve and fires the emblem onto the screen
/// with a flash, two shock rings and sparks; the name focuses in under it,
/// then the tagline. It stays up until [gameSplashHeld], then fades to
/// the title screen.
///
/// [child] (the app's navigator) is built underneath from the start, so
/// the title screen loads while this plays, but it is not painted and its
/// animations are held until the fade begins. A tap skips to the fade.
class GameSplash extends ConsumerStatefulWidget {
  /// Shows the splash over [child].
  const new({required this.child, super.key});

  /// The app, revealed when the splash fades.
  final Widget child;

  /// The emblem drawn at the centre.
  static const String emblem = 'assets/branding/logo_foreground.png';

  @override
  ConsumerState<GameSplash> createState() => _GameSplashState();
}

/// The splash's own animation, before the hold and the fade.
const Duration _play = Duration(milliseconds: 2600);

/// The fade into the title screen.
const Duration _exit = Duration(milliseconds: 550);

/// Moments of the animation, as fractions of [_play].
const double _trailStart = 0.04;
const double _impact = 0.36;
const double _nameStart = 0.46;
const double _nameEnd = 0.70;
const double _taglineStart = 0.66;
const double _taglineEnd = 0.86;

class _GameSplashState extends ConsumerState<GameSplash>
    with TickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: _play,
  )..addListener(_onTick);
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: _exit,
  );
  final _Scene _scene = _Scene();

  var _shotPlayed = false;
  var _exiting = false;
  var _done = false;
  var _imageCached = false;

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imageCached) {
      _imageCached = true;
      unawaited(precacheImage(const AssetImage(GameSplash.emblem), context));
    }
  }

  Future<void> _run() async {
    // Built under the studio intro, so start only once it is over.
    await studioIntroFinished;
    if (!mounted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _anim.value = 1;
      _shotPlayed = true;
    } else {
      await _anim.forward().orCancel.catchError((_) {});
    }
    await gameSplashHeld;
    _leave();
  }

  void _onTick() {
    if (!_shotPlayed && _anim.value >= _impact) {
      _shotPlayed = true;
      ref.read(audioServiceProvider).play(Sfx.shot, volume: 0.8);
    }
  }

  void _leave() {
    if (!mounted || _exiting) return;
    setState(() => _exiting = true);
    unawaited(
      _fade.forward().orCancel.then((_) {
        if (mounted) setState(() => _done = true);
      }, onError: (_) {}),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: !_exiting,
          child: TickerMode(
            enabled: _exiting,
            child: KeyedSubtree(
              key: const ValueKey('splash-app'),
              child: widget.child,
            ),
          ),
        ),
        if (!_done)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _leave,
            child: AnimatedBuilder(
              animation: _fade,
              builder: (context, child) {
                final t = Curves.easeInCubic.transform(_fade.value);
                return Opacity(
                  opacity: 1 - t,
                  child: Transform.scale(scale: 1 + 0.06 * t, child: child),
                );
              },
              child: _SplashScene(anim: _anim, scene: _scene),
            ),
          ),
      ],
    );
  }
}

/// The splash's layout and widgets for one frame.
class _SplashScene extends StatelessWidget {
  const new({required this.anim, required this.scene});

  final Animation<double> anim;
  final _Scene scene;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'CurveShot',
      container: true,
      // Above the navigator, so it brings its own Material: the theme's
      // font and text style, and no debug underline.
      child: Material(
        color: Palette.night,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final layout = _Layout(size);
            return AnimatedBuilder(
              animation: anim,
              builder: (context, _) {
                final t = anim.value;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _ScenePainter(scene, t, layout)),
                    _emblem(layout, t),
                    _name(layout, t),
                    _tagline(layout, t),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _emblem(_Layout l, double t) {
    final pop = _ease(t, _impact - 0.02, _impact + 0.16);
    if (pop <= 0) return const SizedBox.shrink();
    final scale = 0.55 + 0.45 * Curves.elasticOut.transform(pop);
    // A slow float once it has landed, so the card never sits dead still.
    final bob = math.sin(t * math.pi * 2) * l.emblem * 0.012;
    return Positioned(
      left: l.center.dx - l.emblem / 2,
      top: l.center.dy - l.emblem / 2 + bob,
      width: l.emblem,
      height: l.emblem,
      child: Opacity(
        opacity: _ease(t, _impact - 0.02, _impact + 0.05),
        child: Transform.scale(
          scale: scale,
          child: const Image(
            image: AssetImage(GameSplash.emblem),
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }

  Widget _name(_Layout l, double t) {
    final k = _ease(t, _nameStart, _nameEnd, Curves.easeOutCubic);
    if (k <= 0) return const SizedBox.shrink();
    final blur = 14 * (1 - k);
    return Positioned(
      left: 0,
      right: 0,
      top: l.nameTop + 18 * (1 - k),
      child: Opacity(
        opacity: k,
        child: ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur * 0.4),
          enabled: blur > 0.3,
          child: Center(
            child: SizedBox(
              width: l.size.width * 0.9,
              child: NeonTitle(fontSize: l.nameSize, animate: k >= 1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tagline(_Layout l, double t) {
    final k = _ease(t, _taglineStart, _taglineEnd, Curves.easeOut);
    if (k <= 0) return const SizedBox.shrink();
    return Positioned(
      left: 0,
      right: 0,
      top: l.taglineTop,
      child: Opacity(
        opacity: k,
        child: Text(
          'TAP TO FLIP GRAVITY',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: l.taglineSize,
            fontWeight: FontWeight.w700,
            // Letters draw together as it appears.
            letterSpacing: l.taglineSize * (0.55 + 0.5 * (1 - k)),
            color: Palette.white.withValues(alpha: 0.82),
            shadows: [
              Shadow(
                color: Palette.cyan.withValues(alpha: 0.6),
                blurRadius: 10,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where everything sits for a screen of [size]: the emblem a little above
/// the middle, the name under it, the tagline under that. Works upright and
/// sideways by sizing from the shorter side.
class _Layout {
  new(this.size)
    : emblem = math.min(math.min(size.width * 0.5, size.height * 0.36), 360) {
    nameSize = math.min(emblem * 0.30, size.width * 0.11);
    center = Offset(size.width / 2, size.height * 0.5 - emblem * 0.30);
    nameTop = center.dy + emblem * 0.46;
    taglineSize = math.max(12, nameSize * 0.24);
    taglineTop = nameTop + nameSize * 1.45;
  }

  final Size size;
  final double emblem;
  late final double nameSize;
  late final Offset center;
  late final double nameTop;
  late final double taglineSize;
  late final double taglineTop;
}

/// Everything the painter keeps between frames: paints, paths and the
/// spark burst, made once.
class _Scene {
  final Paint fill = Paint();
  final Paint stroke = Paint()..style = PaintingStyle.stroke;
  final Paint glow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
  final Paint core = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Path trail = Path();
  final Path grid = Path();

  /// The same burst every launch: a title card is film, not a dice roll.
  final List<(double angle, double reach, double size, Color color)> sparks =
      () {
        final rng = math.Random(11);
        const colors = [Palette.cyan, Palette.magenta, Palette.white];
        return [
          for (var i = 0; i < 28; i++)
            (
              i / 28 * math.pi * 2 + rng.nextDouble() * 0.3,
              0.55 + rng.nextDouble() * 0.6,
              2.5 + rng.nextDouble() * 3,
              colors[i % colors.length],
            ),
        ];
      }();

  Size _trailFor = Size.zero;
  ui.PathMetric? _metric;

  /// The trail's curve for this layout: in from low on the left, a wide
  /// loop under the emblem, and up into it, the way the emblem's own
  /// swoosh bends.
  ui.PathMetric trailMetric(_Layout l) {
    if (_trailFor != l.size || _metric == null) {
      _trailFor = l.size;
      final c = l.center;
      final r = l.emblem;
      trail
        ..reset()
        ..moveTo(-r * 0.2, c.dy + r * 1.1)
        ..cubicTo(
          c.dx - r * 1.4,
          c.dy + r * 0.95,
          c.dx - r * 0.95,
          c.dy - r * 0.15,
          c.dx - r * 0.42,
          c.dy - r * 0.02,
        )
        ..cubicTo(
          c.dx - r * 0.2,
          c.dy + r * 0.04,
          c.dx - r * 0.05,
          c.dy + r * 0.02,
          c.dx,
          c.dy,
        );
      _metric = trail.computeMetrics().first;
    }
    return _metric!;
  }
}

class _ScenePainter extends CustomPainter {
  new(this.scene, this.t, this.layout);

  final _Scene scene;
  final double t;
  final _Layout layout;

  @override
  void paint(Canvas canvas, Size size) {
    // A paint's colour alpha also dims its shader, and the sparks and rings
    // leave theirs low: start each frame opaque.
    scene.fill.color = const Color(0xFFFFFFFF);
    scene.stroke.color = const Color(0xFFFFFFFF);
    _paintSky(canvas, size);
    _paintGrid(canvas, size);
    _paintTrail(canvas);
    _paintImpact(canvas);
  }

  /// A violet horizon glow and a blue bloom behind the emblem, rising in.
  void _paintSky(Canvas canvas, Size size) {
    final k = _ease(t, 0, 0.25, Curves.easeOut);
    if (k <= 0) return;
    final c = layout.center;
    final horizon = size.height * 0.78;
    scene.fill.shader = ui.Gradient.linear(
      Offset(0, horizon - size.height * 0.45),
      Offset(0, horizon),
      [
        Palette.violet.withValues(alpha: 0),
        Palette.violet.withValues(alpha: 0.85 * k),
      ],
    );
    canvas.drawRect(Offset.zero & size, scene.fill);
    final glowR = layout.emblem * 1.5;
    final pulse =
        _ease(t, _impact, _impact + 0.06) *
        (1 - _ease(t, _impact + 0.06, _impact + 0.35));
    scene.fill.shader = ui.Gradient.radial(
      c,
      glowR,
      [
        Palette.blue.withValues(alpha: (0.28 + 0.3 * pulse) * k),
        Palette.magenta.withValues(alpha: 0.08 * k),
        Palette.blue.withValues(alpha: 0),
      ],
      const [0, 0.55, 1],
    );
    canvas.drawCircle(c, glowR, scene.fill);
    scene.fill.shader = null;
  }

  /// A synthwave floor grid rolling toward the viewer under the horizon.
  void _paintGrid(Canvas canvas, Size size) {
    final k = _ease(t, 0.05, 0.35, Curves.easeOut);
    if (k <= 0) return;
    final horizon = size.height * 0.78;
    final depth = size.height - horizon;
    final mid = size.width / 2;
    final g = scene.grid..reset();
    // Lines running away to a vanishing point on the horizon.
    for (var i = -12; i <= 12; i++) {
      final x = mid + i * size.width * 0.09;
      g
        ..moveTo(mid + (x - mid) * 0.12, horizon)
        ..lineTo(mid + (x - mid) * 2.2, size.height);
    }
    // Cross lines, bunched toward the horizon, scrolling forward.
    final roll = (t * 2.4) % 1;
    for (var i = 0; i < 9; i++) {
      final z = (i + roll) / 9;
      final y = horizon + depth * z * z;
      g
        ..moveTo(0, y)
        ..lineTo(size.width, y);
    }
    scene.stroke
      ..strokeWidth = 1.2
      ..shader = ui.Gradient.linear(
        Offset(0, horizon),
        Offset(0, size.height),
        [
          Palette.magenta.withValues(alpha: 0),
          Palette.magenta.withValues(alpha: 0.38 * k),
          Palette.blue.withValues(alpha: 0.5 * k),
        ],
        const [0, 0.35, 1],
      );
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, horizon, size.width, size.height))
      ..drawPath(g, scene.stroke)
      ..restore();
    scene.stroke.shader = null;
    // The horizon line itself.
    scene.stroke
      ..strokeWidth = 2
      ..color = Palette.magenta.withValues(alpha: 0.55 * k);
    canvas.drawLine(
      Offset(0, horizon),
      Offset(size.width, horizon),
      scene.stroke,
    );
  }

  /// The bullet's light trail: drawn along its curve up to the impact,
  /// ice blue at the tail and hot pink at the head, then cooling away.
  void _paintTrail(Canvas canvas) {
    final draw = _ease(t, _trailStart, _impact, Curves.easeInOutCubic);
    if (draw <= 0) return;
    final fade = 1 - _ease(t, _impact + 0.04, _impact + 0.3, Curves.easeOut);
    if (fade <= 0) return;
    final metric = scene.trailMetric(layout);
    final end = metric.length * draw;
    // A comet: only the last stretch of the path is lit.
    final start = math.max(0, end - metric.length * 0.75).toDouble();
    final seg = metric.extractPath(start, end);
    final from = metric.getTangentForOffset(start)?.position ?? Offset.zero;
    final to = metric.getTangentForOffset(end)?.position ?? Offset.zero;
    final w = layout.emblem * 0.05;
    final shader = ui.Gradient.linear(
      from,
      to,
      [
        Palette.cyan.withValues(alpha: 0),
        Palette.cyan.withValues(alpha: fade),
        Palette.magenta.withValues(alpha: fade),
      ],
      const [0, 0.45, 1],
    );
    scene.glow
      ..strokeWidth = w * 2.6
      ..shader = shader;
    scene.core
      ..strokeWidth = w * 0.7
      ..shader = ui.Gradient.linear(from, to, [
        Palette.white.withValues(alpha: 0),
        Palette.white.withValues(alpha: 0.95 * fade),
      ]);
    canvas
      ..drawPath(seg, scene.glow)
      ..drawPath(seg, scene.core);
    scene.glow.shader = null;
    scene.core.shader = null;

    // The glowing head, until it hits.
    if (draw < 1) {
      scene.fill.shader = ui.Gradient.radial(
        to,
        w * 3,
        [
          Palette.white,
          Palette.magenta.withValues(alpha: 0.6),
          Palette.magenta.withValues(alpha: 0),
        ],
        const [0, 0.35, 1],
      );
      canvas.drawCircle(to, w * 3, scene.fill);
      scene.fill.shader = null;
    }
  }

  /// The hit: a white flash, an ice and a pink shock ring, and sparks.
  void _paintImpact(Canvas canvas) {
    final age = t - _impact;
    if (age <= 0) return;
    final c = layout.center;
    final r = layout.emblem;

    final flash = 1 - _ease(t, _impact, _impact + 0.14, Curves.easeOut);
    if (flash > 0) {
      scene.fill.shader = ui.Gradient.radial(
        c,
        r * 0.9,
        [
          Palette.white.withValues(alpha: 0.85 * flash),
          Palette.cyan.withValues(alpha: 0.25 * flash),
          Palette.cyan.withValues(alpha: 0),
        ],
        const [0, 0.4, 1],
      );
      canvas.drawCircle(c, r * 0.9, scene.fill);
      scene.fill.shader = null;
    }

    for (final (delay, color) in const [
      (0.0, Palette.cyan),
      (0.05, Palette.magenta),
    ]) {
      final k = _ease(
        t,
        _impact + delay,
        _impact + delay + 0.3,
        Curves.easeOutCubic,
      );
      if (k <= 0 || k >= 1) continue;
      scene.stroke
        ..strokeWidth = r * 0.018 * (1 - k) + 1
        ..color = color.withValues(alpha: 0.85 * (1 - k));
      canvas.drawCircle(c, r * (0.35 + 0.95 * k), scene.stroke);
    }

    final life = _ease(t, _impact, _impact + 0.32);
    if (life >= 1) return;
    final travel = 1 - math.pow(1 - life, 3).toDouble();
    final alpha = life < 0.6 ? 1.0 : 1 - (life - 0.6) / 0.4;
    for (final (angle, reach, side, color) in scene.sparks) {
      final d = r * (0.3 + reach * travel);
      final at = c + Offset(math.cos(angle), math.sin(angle)) * d;
      scene.fill.color = color.withValues(alpha: alpha);
      canvas.drawCircle(at, side * (1 - 0.5 * life), scene.fill);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.t != t || old.layout.size != layout.size;
}

/// 0 before [start], 1 after [end], [curve] in between.
double _ease(
  double t,
  double start,
  double end, [
  Curve curve = Curves.linear,
]) {
  if (t <= start) return 0;
  if (t >= end) return 1;
  return curve.transform((t - start) / (end - start));
}
