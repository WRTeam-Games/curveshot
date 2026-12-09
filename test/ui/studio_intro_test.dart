import 'package:curveshot/wrteam_intro/studio_intro.dart';
import 'package:curveshot/wrteam_intro/studio_logo_paths.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The overlay is the only black `ColoredBox` on screen.
final Finder _overlay = find.byWidgetPredicate(
  (w) => w is ColoredBox && w.color == const Color(0xFF000000),
);

/// The app under the intro, found even while it is held offstage.
final Finder _appBehind = find.byKey(
  const ValueKey('app'),
  skipOffstage: false,
);

/// Plays [ms] milliseconds of real 60Hz frames. The intro moves at most
/// about two frames' worth per frame, so a single long `pump` is not
/// time passing for it — see `_maxStepMs`.
Future<void> _play(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Widget _app({VoidCallback? onTap}) => StudioIntro(
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GestureDetector(
      onTap: onTap,
      child: const ColoredBox(color: Color(0xFF3B6B3A)),
    ),
  ),
);

void main() {
  test('the brand paths parse into the shapes the brand file draws', () {
    final strokes = [for (final d in wrteamWStrokes) parseSvgPath(d)];
    expect(strokes, hasLength(4));
    final w = strokes
        .map((p) => p.getBounds())
        .reduce((a, b) => a.expandToInclude(b));
    // The W spans x 0-256 and y 41-182 in `horizontal.svg`.
    expect(w.left, closeTo(2.5, 2));
    expect(w.right, closeTo(254, 2));
    expect(w.top, closeTo(42.8, 2));
    expect(w.bottom, closeTo(180.2, 2));

    final word = parseSvgPath(wrteamGamesWordmark).getBounds();
    expect(word.left, greaterThan(w.right + 50));
    expect(word.right, lessThan(918));
  });

  test('anything but absolute M L H V C Z is refused, not misdrawn', () {
    expect(() => parseSvgPath('M0 0l10 10'), throwsFormatException);
  });

  testWidgets('plays over the app, then gets out of its way', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(onTap: () => taps++));
    var released = false;
    studioIntroFinished.then((_) => released = true).ignore();

    await _play(tester, 1000);
    expect(_overlay, findsWidgets);
    // The app is built underneath from the start, so it can boot while
    // the logo plays — but held offstage, unpainted, while the black
    // covers it.
    expect(_appBehind, findsOneWidget);
    expect(find.byKey(const ValueKey('app')), findsNothing);
    expect(released, isFalse);

    await _play(tester, 3500);
    expect(_overlay, findsNothing);
    expect(released, isTrue);

    await tester.tap(find.byType(ColoredBox));
    expect(taps, 1);
  });

  testWidgets('warms up hidden, and only then starts the clock', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    // The warm-up frames: the intro drawn, then covered by black.
    await tester.pump();
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Stack &&
            w.children.length == 2 &&
            w.children.last is ColoredBox,
      ),
      findsOneWidget,
    );
    // Long after the warm-up the intro is still running: it started its
    // clock afterwards rather than spending its time on it.
    await _play(tester, 3000);
    expect(_overlay, findsWidgets);
  });

  testWidgets('a long frame slows the intro rather than skipping it', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await _play(tester, 400);
    // One 3s hitch: by the wall clock the intro would be nearly over.
    await tester.pump(const Duration(seconds: 3));
    expect(_overlay, findsWidgets);
    await _play(tester, 1500);
    expect(_overlay, findsWidgets);
  });

  testWidgets('the game splash gets its moment after the intro', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    var held = false;
    gameSplashHeld.then((_) => held = true).ignore();

    // The intro is over...
    await _play(tester, 4500);
    expect(_overlay, findsNothing);
    expect(held, isFalse);

    // ...and the game's own splash has had its time.
    await tester.pump(gameSplashMinimum);
    expect(held, isTrue);
  });

  testWidgets('a tap skips straight to the fade', (tester) async {
    await tester.pumpWidget(_app());
    await _play(tester, 500);
    await tester.tapAt(const Offset(10, 10));
    // Only the fade is left, which is well under the full intro.
    await _play(tester, 600);
    expect(_overlay, findsNothing);
  });

  testWidgets('with reduce motion, the finished lockup shows and fades', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _app(),
      ),
    );
    await _play(tester, 1100);
    expect(_overlay, findsNothing);
  });
}
