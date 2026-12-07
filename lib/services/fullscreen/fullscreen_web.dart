import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('document')
external JSObject get _document;

@JS('screen')
external JSObject get _screen;

@JS('navigator')
external JSObject get _navigator;

JSObject get _root => _document.getProperty<JSObject>('documentElement'.toJS);

/// True when the browser supports the Fullscreen API.
bool supported() => _root.has('requestFullscreen');

/// True while the page is full screen.
bool active() =>
    _document.getProperty<JSAny?>('fullscreenElement'.toJS) != null;

/// Requests full screen, then tries to lock the orientation to landscape.
Future<void> enter({bool lockLandscape = false}) async {
  try {
    if (supported() && !active()) {
      final p = _root.callMethod<JSPromise<JSAny?>?>('requestFullscreen'.toJS);
      if (p != null) await p.toDart;
    }
    if (lockLandscape && _screen.has('orientation')) {
      final o = _screen.getProperty<JSObject>('orientation'.toJS);
      if (o.has('lock')) {
        final p = o.callMethod<JSPromise<JSAny?>?>(
          'lock'.toJS,
          'landscape'.toJS,
        );
        if (p != null) await p.toDart;
      }
    }
  } on Object {
    // Not allowed here (iPhone Safari, no gesture, an iframe): carry on.
  }
}

/// Leaves full screen.
Future<void> exit() async {
  try {
    if (!active()) return;
    final p = _document.callMethod<JSPromise<JSAny?>?>('exitFullscreen'.toJS);
    if (p != null) await p.toDart;
  } on Object {
    // Already left.
  }
}

/// True on a touch-first browser (a phone or tablet).
bool touchBrowser() {
  final points = _navigator.getProperty<JSNumber?>('maxTouchPoints'.toJS);
  return (points?.toDartInt ?? 0) > 0;
}
