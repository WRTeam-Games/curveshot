import 'package:curveshot/services/fullscreen/fullscreen_stub.dart'
    if (dart.library.js_interop) 'package:curveshot/services/fullscreen/fullscreen_web.dart'
    as impl;

/// Browser full screen. Does nothing outside the web, where the app is
/// already full screen.
abstract final class Fullscreen {
  /// True when full screen can be toggled (the web, in a browser that
  /// supports it).
  static bool get supported => impl.supported();

  /// True while the page is full screen.
  static bool get active => impl.active();

  /// Goes full screen and, on phones that allow it, locks to landscape.
  /// Must run inside a user gesture (a tap or key press). Failures are
  /// ignored: the game works either way.
  static Future<void> enter({bool lockLandscape = false}) =>
      impl.enter(lockLandscape: lockLandscape);

  /// Leaves full screen.
  static Future<void> exit() => impl.exit();

  /// True on a touch device in a browser (a phone or tablet).
  static bool get touchBrowser => impl.touchBrowser();
}
