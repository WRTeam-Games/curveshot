import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:curveshot/wrteam_intro/studio_logo_paths.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';

/// Completes when the studio intro has finished and the game is on show.
///
/// For anything that must not happen behind the intro: music (the intro
/// is silent on purpose) and OS permission dialogs, which
/// would otherwise land on top of the logo. Already complete when no
/// intro is running — in tests, and for the rest of the process once it
/// has played — so waiting on it costs nothing there.
Future<void> get studioIntroFinished => _running?.future ?? Future.value();
Completer<void>? _running;

/// Completes once the game's own splash — its title / key art — has
/// been on screen for [gameSplashMinimum] after the studio intro.
///
/// The app loads under the intro, so on a warm launch it is often ready
/// before the intro ends, and without this hold the intro would fade
/// straight into the home screen and the game's title card would never be
/// seen. Studio first, then the game, every launch. A slow load already
/// keeps the splash up longer than this, so it costs nothing there.
///
/// Like [studioIntroFinished], already complete when no intro ran.
Future<void> get gameSplashHeld {
  final running = _running;
  if (running == null) return Future.value();
  return _held ??= running.future.then(
    (_) => Future<void>.delayed(gameSplashMinimum),
  );
}

Future<void>? _held;

/// How long the game's splash stays up after the studio intro, at least.
const Duration gameSplashMinimum = Duration(milliseconds: 1600);

/// The WRTeam Games ident: the studio's W drawn stroke by stroke on pure
/// black, igniting, landing on its base, then sliding over to make room
/// for the "Games" wordmark — and fading away to reveal the game.
///
/// **Over the app, not before it.** [child] is built and running
/// underneath from the first frame, so start-up checks, sign-in and
/// downloads all happen while the logo plays. On a slow connection the
/// intro costs the player no time at all; on a fast one it costs at most
/// [_total], plus [gameSplashMinimum] of the game's own splash after it.
///
/// Plays once per process: it sits above every `MaterialApp` your root
/// widget may swap between, so none of those swaps replays it. A tap
/// skips to the fade, and with the system's reduce-motion setting on the
/// animation is skipped and the finished lockup simply shows and fades.
///
/// Drawn from the brand file's own paths (see `studio_logo_paths.dart`)
/// with no image and no SVG library, which is what lets each stroke of
/// the W move on its own.
class StudioIntro extends StatefulWidget {
  /// Plays the intro over [child].
  const new({required this.child, super.key});

  /// The app, built and loading underneath from the first frame.
  final Widget child;

  /// Parses the logo's shapes now rather than on the intro's first frame.
  ///
  /// Call it in `main` before `runApp`, while the native launch screen is
  /// still up: the parse is a few milliseconds of work that would
  /// otherwise land on the slowest frame of the launch. Safe to call more
  /// than once, and the intro does it itself if nobody has.
  static void precache() => _Marks.instance;

  @override
  State<StudioIntro> createState() => _StudioIntroState();
}

/// The whole intro, fade included. Every moment below is in milliseconds
/// from the start; the painter works in the same unit.
const Duration _total = Duration(milliseconds: 3700);
const double _exitStartMs = 3250;
const double _settledMs = 2800;

/// The app underneath starts painting this long before the fade begins,
/// while the black is still fully opaque — so its first paint (a large
/// image going up to the GPU, say) happens out of sight.
const double _revealAppMs = 250;

/// Moments of the intro drawn once, hidden under the black, before it
/// starts: one for each kind of drawing it does — strokes and their
/// glowing tips, the flash, the shockwaves and sparks, the white base,
/// the sheen, the wordmark wipe, the settled lockup and the fade.
///
/// **This is the first-launch fix.** The GPU builds the programs it
/// needs for a kind of drawing the first time it meets it, and caches
/// them on disk for every launch after. Without this, that first meeting
/// happened mid-intro on a fresh install — the ignition stuttered once,
/// then never again. Drawing every moment once while the screen is still
/// black moves that cost to where nobody can see it.
const List<double> _warmUpMoments = [
  300,
  650,
  900,
  1030,
  1150,
  1300,
  1450,
  1700,
  1900,
  2300,
  2600,
  3000,
  3400,
];

/// The most one frame may move the intro on, in milliseconds — about two
/// frames at 60Hz.
///
/// A launch is the busiest moment in an app's life, and a frame that
/// takes 200ms there is not unusual on a first install. Following the
/// wall clock, the intro would jump 200ms ahead and a stroke would
/// appear rather than draw; capped, it slows for a moment instead, which
/// nobody notices.
const double _maxStepMs = 34;

class _StudioIntroState extends State<StudioIntro>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);

  /// Where the intro is, in milliseconds.
  final ValueNotifier<double> _ms = ValueNotifier(0);

  /// While warming up: the moment being drawn hidden. Null otherwise.
  double? _warmUpMs;

  Duration _lastTick = Duration.zero;
  var _appShown = false;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _running = Completer<void>();
    _held = null;
    StudioIntro.precache();
    // After the first frame, which is the app's own — the heaviest one —
    // so the warm-up does not add to it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmUpThenPlay());
  }

  Future<void> _warmUpThenPlay() async {
    if (!mounted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      // Reduce motion: the finished lockup, held, then the fade.
      _ms.value = _settledMs;
    } else {
      for (final moment in _warmUpMoments) {
        if (!mounted) return;
        setState(() => _warmUpMs = moment);
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted) return;
      setState(() => _warmUpMs = null);
      // One plain black frame between the warm-up and the first real one.
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted || _done) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final step = (elapsed - _lastTick).inMicroseconds / 1000;
    _lastTick = elapsed;
    final next = _ms.value + math.min(step, _maxStepMs);
    if (!_appShown && next >= _exitStartMs - _revealAppMs) {
      setState(() => _appShown = true);
    }
    if (next >= _total.inMilliseconds) {
      _ms.value = _total.inMilliseconds.toDouble();
      _ticker.stop();
      _finish();
      return;
    }
    _ms.value = next;
  }

  void _finish() {
    if (_done) return;
    setState(() {
      _done = true;
      _appShown = true;
    });
    if (!(_running?.isCompleted ?? true)) _running!.complete();
  }

  void _skip() {
    if (_ms.value < _exitStartMs) {
      _ms.value = _exitStartMs;
      if (!_appShown) setState(() => _appShown = true);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _ms.dispose();
    // A torn-down intro must not leave music and prompts waiting forever.
    if (!(_running?.isCompleted ?? true)) _running!.complete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warmUp = _warmUpMs;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Built and running from the first frame, so the app boots while
          // the logo plays — but not *painted* while the black covers it,
          // and its own animations held, so the intro has the GPU to
          // itself. Always the same widgets around it, so flipping the
          // flags never rebuilds the app's state.
          Offstage(
            offstage: !_appShown,
            child: TickerMode(
              enabled: _appShown,
              child: KeyedSubtree(
                key: const ValueKey('app'),
                child: widget.child,
              ),
            ),
          ),
          if (!_done)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _skip,
              child: warmUp != null
                  // Drawn for real, then covered: the GPU does all the work
                  // of this moment, and the screen stays black.
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          size: Size.infinite,
                          painter: _IdentPainter(warmUp),
                        ),
                        const ColoredBox(color: Color(0xFF000000)),
                      ],
                    )
                  : ValueListenableBuilder<double>(
                      valueListenable: _ms,
                      builder: (context, ms, _) {
                        final fade = _ease(
                          ms,
                          _exitStartMs,
                          _total.inMilliseconds.toDouble(),
                          Curves.easeInCubic,
                        );
                        return Opacity(
                          opacity: 1 - fade,
                          child: ColoredBox(
                            color: const Color(0xFF000000),
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: _IdentPainter(ms),
                            ),
                          ),
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
}

/// 0 before [start], 1 after [end], [curve] in between.
double _ease(
  double ms,
  double start,
  double end, [
  Curve curve = Curves.linear,
]) {
  if (ms <= start) return 0;
  if (ms >= end) return 1;
  return curve.transform((ms - start) / (end - start));
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

const Color _red = Color(0xFFFF004D);
const Color _ink = Color(0xFF0A0A0A);
const Color _white = Color(0xFFFFFFFF);

/// The W's outline, from the brand file (11.6 at the 580-wide mark, which
/// the lockup draws at 256 wide).
const double _wOutline = 5.12727;

/// How far the white base sits under the W, again the brand file's own
/// offset. The wordmark has none on black — see [_IdentPainter
/// ._paintWordmark].
const double _wBaseDrop = 7.0721;

/// When each stroke of the W starts drawing, in the file's paint order
/// (right leg, inner falling, left leg, inner rising) — which is not the
/// order a pen draws a W in. The pen goes left leg down, inner up, inner
/// down, right leg up, and these times follow the pen.
const List<double> _strokeStart = [620, 480, 200, 340];

/// Which way each stroke draws: `true` from the top down.
const List<bool> _strokeFalls = [false, true, true, false];
const double _strokeMs = 380;

const double _igniteMs = 1000;

/// The logo's shapes, parsed once.
class _Marks {
  new _() {
    strokes = [for (final d in wrteamWStrokes) parseSvgPath(d)];
    // A real union, not the strokes added into one path: the two inner
    // strokes overlap at the top and wind in opposite directions, so as
    // one path that overlap cancels out to a hole — and the flash and
    // sheen, which are clipped to this, left a red triangle there.
    final union = strokes.reduce(
      (a, b) => Path.combine(PathOperation.union, a, b),
    );
    w = union;
    wBounds = union.getBounds();
    word = parseSvgPath(wrteamGamesWordmark);
    wordOutline = parseSvgPath(wrteamGamesOutline);
    // The outline is the outermost edge of the wordmark.
    wordBounds = wordOutline.getBounds();
    lockup = wBounds.expandToInclude(wordBounds);
    strokeBounds = [for (final s in strokes) s.getBounds()];
    sparks = _Spark.burst(wBounds);
  }

  static final _Marks instance = _Marks._();

  late final List<Path> strokes;
  late final List<Rect> strokeBounds;
  late final Path w;
  late final Rect wBounds;
  late final Path word;
  late final Path wordOutline;
  late final Rect wordBounds;
  late final Rect lockup;
  late final List<_Spark> sparks;
}

class _IdentPainter extends CustomPainter {
  new(this.ms);

  final double ms;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final m = _Marks.instance;
    final center = size.center(Offset.zero);

    // Where the marks sit. First the W alone, centred and large; then the
    // whole lockup, centred and a little smaller, the W gliding left to
    // make room for the wordmark.
    // Each is held to a share of the width *and* of the height, by the
    // mark's own proportions, so a sideways phone gets as big a mark as an
    // upright one rather than one sized as if the W were square.
    final soloScale =
        math.min(
          math.min(
            size.width * 0.46,
            size.height * 0.30 * m.wBounds.width / m.wBounds.height,
          ),
          260,
        ) /
        m.wBounds.width;
    // The lockup is wide and short, so on a sideways phone it is the
    // height that limits it rather than the width.
    final lockupScale =
        math.min(
          math.min(
            size.width * 0.80,
            size.height * 0.30 * m.lockup.width / m.lockup.height,
          ),
          560,
        ) /
        m.lockup.width;
    final glide = _ease(ms, 1950, 2550, Curves.easeInOutCubic);
    final exitGrow = 1 + 0.05 * _ease(ms, _exitStartMs, 3700, Curves.easeIn);
    final scale = _lerp(soloScale, lockupScale, glide) * exitGrow;
    final focus = Offset.lerp(m.wBounds.center, m.lockup.center, glide)!;

    final wCenterOnScreen = center + (m.wBounds.center - focus) * scale;
    _paintGlow(canvas, wCenterOnScreen, m.wBounds.width * scale);

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..translate(-focus.dx, -focus.dy);

    _paintShockwaves(canvas, m);
    // Behind the W, so they burst out from under its edges: drawn on top
    // they start inside it and sit on the letter as stray red pixels.
    _paintSparks(canvas, m);
    _paintW(canvas, m);
    _paintWordmark(canvas, m);

    canvas.restore();
  }

  /// A soft red light behind the W: flares with the ignition, then
  /// settles to a slow breath for as long as the logo is up.
  void _paintGlow(Canvas canvas, Offset at, double wWidth) {
    final rise = _ease(ms, _igniteMs - 150, _igniteMs + 60, Curves.easeOut);
    final settle = _ease(ms, _igniteMs + 60, _igniteMs + 800, Curves.easeOut);
    final breath = 0.03 * math.sin((ms - 1800) / 1000 * math.pi * 1.4);
    final strength =
        rise * _lerp(0.55, 0.20 + (ms > 1800 ? breath : 0), settle);
    if (strength <= 0) return;
    final radius = wWidth * _lerp(1, 1.5, settle);
    canvas.drawCircle(
      at,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          at,
          radius,
          [
            _red.withValues(alpha: strength),
            _red.withValues(alpha: strength * 0.35),
            _red.withValues(alpha: 0),
          ],
          const [0, 0.45, 1],
        ),
    );
  }

  /// Two rings thrown out by the ignition: a red one, and a fainter white
  /// one just behind it.
  void _paintShockwaves(Canvas canvas, _Marks m) {
    final c = m.wBounds.center;
    final w = m.wBounds.width;
    for (final (delay, color, peak) in [
      (0.0, _red, 0.75),
      (110.0, _white, 0.35),
    ]) {
      final t = _ease(
        ms,
        _igniteMs + delay,
        _igniteMs + delay + 750,
        Curves.easeOutCubic,
      );
      if (t <= 0 || t >= 1) continue;
      canvas.drawCircle(
        c,
        w * _lerp(0.45, 1.6, t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _lerp(9, 0.8, t)
          ..color = color.withValues(alpha: peak * (1 - t)),
      );
    }
  }

  void _paintW(Canvas canvas, _Marks m) {
    if (ms < _strokeStart[2]) return;

    // The punch: the W kicks outward when it ignites and springs back.
    final u = _ease(ms, _igniteMs, _igniteMs + 650);
    final punch = u > 0 && u < 1
        ? 1 + 0.11 * math.sin(u * math.pi * 2.2) * math.exp(-4.5 * u)
        : 1.0;
    final c = m.wBounds.center;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(punch)
      ..translate(-c.dx, -c.dy);

    // The white base the W lands on, dropping out from under it.
    final drop =
        _wBaseDrop * Curves.easeOutBack.transform(_ease(ms, 1250, 1650));
    if (drop > 0.05) {
      final base = Paint()..color = _white;
      final baseEdge = Paint()
        ..color = _white
        ..style = PaintingStyle.stroke
        ..strokeWidth = _wOutline
        ..strokeJoin = StrokeJoin.miter;
      canvas
        ..save()
        ..translate(0, drop);
      for (final s in m.strokes) {
        canvas
          ..drawPath(s, base)
          ..drawPath(s, baseEdge);
      }
      canvas.restore();
    }

    for (var i = 0; i < m.strokes.length; i++) {
      _paintStroke(canvas, m, i);
    }

    // The ignition flash, and the sheen that crosses the W once it has
    // settled — both only where the W is.
    final flash =
        _ease(ms, _igniteMs - 20, _igniteMs + 50) *
        (1 - _ease(ms, _igniteMs + 50, _igniteMs + 480, Curves.easeOut));
    final sheen = _ease(ms, 1550, 2050, Curves.easeInOutSine);
    if (flash > 0 || (sheen > 0 && sheen < 1)) {
      canvas
        ..save()
        ..clipPath(m.w);
      if (flash > 0) {
        canvas.drawRect(
          m.wBounds.inflate(10),
          Paint()..color = _white.withValues(alpha: 0.9 * flash),
        );
      }
      if (sheen > 0 && sheen < 1) {
        final b = m.wBounds;
        final x = _lerp(b.left - 80, b.right + 80, sheen);
        final from = Offset(x - 40, b.top);
        final to = Offset(x + 10, b.bottom);
        canvas.drawRect(
          b,
          Paint()
            ..shader = ui.Gradient.linear(
              from,
              to,
              [
                _white.withValues(alpha: 0),
                _white.withValues(alpha: 0.55),
                _white.withValues(alpha: 0),
              ],
              const [0, 0.5, 1],
            ),
        );
      }
      canvas.restore();
    }

    canvas.restore();
  }

  /// One stroke of the W, drawn like a pen: revealed along its length,
  /// white-hot at first and cooling to the brand red, with a bright edge
  /// at the tip while it is still moving.
  void _paintStroke(Canvas canvas, _Marks m, int i) {
    final start = _strokeStart[i];
    final reveal = _ease(ms, start, start + _strokeMs, Curves.easeOutCubic);
    if (reveal <= 0) return;
    final path = m.strokes[i];
    final b = m.strokeBounds[i].inflate(_wOutline);
    final falls = _strokeFalls[i];
    final tipY = falls
        ? _lerp(b.top, b.bottom, reveal)
        : _lerp(b.bottom, b.top, reveal);
    final shown = falls
        ? Rect.fromLTRB(b.left, b.top, b.right, tipY)
        : Rect.fromLTRB(b.left, tipY, b.right, b.bottom);

    final cool = _ease(ms, start + 140, start + 620, Curves.easeOut);
    final fill = Color.lerp(_white, _red, cool)!;

    canvas
      ..save()
      ..clipRect(shown)
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = _wOutline
          ..strokeMiterLimit = 10,
      );

    if (reveal < 1) {
      // The tip: a short white band trailing the leading edge.
      const band = 22.0;
      final from = Offset(0, tipY);
      final to = Offset(0, falls ? tipY - band : tipY + band);
      canvas
        ..clipPath(path)
        ..drawRect(
          b,
          Paint()
            ..shader = ui.Gradient.linear(from, to, [
              _white.withValues(alpha: 0.95),
              _white.withValues(alpha: 0),
            ]),
        );
    }
    canvas.restore();
  }

  /// Square pixel sparks thrown out by the ignition — a pixel
  /// pixel look, in the studio's colours.
  void _paintSparks(Canvas canvas, _Marks m) {
    final age = ms - _igniteMs;
    if (age <= 0) return;
    final paint = Paint();
    for (final s in m.sparks) {
      final t = age / s.lifeMs;
      if (t >= 1) continue;
      final travel =
          s.distance * (1 - math.exp(-3.2 * t)) / (1 - math.exp(-3.2));
      final at = s.from + Offset(math.cos(s.angle), math.sin(s.angle)) * travel;
      final fade = t < 0.55 ? 1.0 : 1 - (t - 0.55) / 0.45;
      // A flicker, so they glitter rather than glide.
      final flicker = (age ~/ 45 + s.phase).isEven ? 1.0 : 0.6;
      final side = s.size * (1 - 0.4 * t);
      paint.color = s.color.withValues(alpha: fade * flicker);
      canvas.drawRect(
        Rect.fromCenter(center: at, width: side, height: side),
        paint,
      );
    }
  }

  /// "Games", wiped in from the left as the W glides over, rising into
  /// place.
  void _paintWordmark(Canvas canvas, _Marks m) {
    final wipe = _ease(ms, 2150, 2750, Curves.easeOutCubic);
    if (wipe <= 0) return;
    final b = m.wordBounds.inflate(4);
    final rise = 10 * (1 - _ease(ms, 2150, 2700, Curves.easeOutCubic));

    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          b.left,
          b.top - 20,
          _lerp(b.left, b.right, wipe),
          b.bottom + 20,
        ),
      )
      ..translate(0, rise)
      // `horizontal.svg`'s wordmark: its letters over its own outline. The
      // file's drop shadow is black, which vanishes on this background,
      // and it is deliberately not turned white the way `main-dark.svg`
      // turns the W's — plain white letters read cleaner beside the W.
      ..drawPath(m.wordOutline, Paint()..color = _ink)
      ..drawPath(m.word, Paint()..color = _white);

    // The wipe's leading edge glows red for as long as it is moving.
    if (wipe < 1) {
      final x = _lerp(b.left, b.right, wipe);
      canvas
        ..clipPath(m.word)
        ..drawRect(
          b,
          Paint()
            ..shader = ui.Gradient.linear(Offset(x, 0), Offset(x - 40, 0), [
              _red.withValues(alpha: 0.9),
              _red.withValues(alpha: 0),
            ]),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IdentPainter old) => old.ms != ms;
}

class _Spark {
  const new({
    required this.from,
    required this.angle,
    required this.distance,
    required this.lifeMs,
    required this.size,
    required this.color,
    required this.phase,
  });

  /// The same burst every launch — an ident is a fixed piece of film,
  /// not a dice roll.
  static List<_Spark> burst(Rect w) {
    final random = math.Random(7);
    const colors = [_red, _white, Color(0xFFFF6B95), _red, _white];
    return [
      for (var i = 0; i < 26; i++)
        () {
          final angle = (i / 26) * math.pi * 2 + random.nextDouble() * 0.4;
          return _Spark(
            from:
                w.center +
                Offset(
                  math.cos(angle) * w.width * 0.28,
                  math.sin(angle) * w.height * 0.28,
                ),
            angle: angle,
            distance: w.width * (0.45 + random.nextDouble() * 0.55),
            lifeMs: 650 + random.nextDouble() * 450,
            size: 4 + random.nextInt(4) * 2.0,
            color: colors[i % colors.length],
            phase: random.nextInt(2),
          );
        }(),
    ];
  }

  final Offset from;
  final double angle;
  final double distance;
  final double lifeMs;
  final double size;
  final Color color;
  final int phase;
}

/// Reads SVG path data made of absolute commands only — M, L, H, V, C and
/// Z — which is all the brand files use. Anything else throws, so a new
/// brand file with relative commands fails loudly in the test rather than
/// drawing something subtly wrong.
Path parseSvgPath(String d) {
  final tokens = RegExp(
    r'[MLHVCZ]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?',
    caseSensitive: false,
  ).allMatches(d).map((m) => m.group(0)!).toList();
  final path = Path();
  var i = 0;
  var x = 0.0;
  var y = 0.0;
  String? command;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    final token = tokens[i];
    if (RegExp('[A-Za-z]').hasMatch(token)) {
      if (!'MLHVCZ'.contains(token)) {
        throw FormatException('unsupported SVG path command "$token"');
      }
      command = token;
      i++;
      if (command == 'Z') {
        path.close();
        continue;
      }
    }
    switch (command) {
      case 'M':
        x = next();
        y = next();
        path.moveTo(x, y);
        // Further pairs after a move are lines, per the SVG spec.
        command = 'L';
      case 'L':
        x = next();
        y = next();
        path.lineTo(x, y);
      case 'H':
        x = next();
        path.lineTo(x, y);
      case 'V':
        y = next();
        path.lineTo(x, y);
      case 'C':
        final x1 = next();
        final y1 = next();
        final x2 = next();
        final y2 = next();
        x = next();
        y = next();
        path.cubicTo(x1, y1, x2, y2, x, y);
      default:
        throw FormatException('path data does not start with a command: $d');
    }
  }
  return path;
}
