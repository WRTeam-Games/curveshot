/// Not on the web: nothing to do.
bool supported() => false;

/// Not on the web: never full screen from here.
bool active() => false;

/// Not on the web: nothing to do.
Future<void> enter({bool lockLandscape = false}) async {}

/// Not on the web: nothing to do.
Future<void> exit() async {}

/// Not on the web.
bool touchBrowser() => false;
