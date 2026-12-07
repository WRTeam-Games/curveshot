import 'dart:async';

import 'package:curveshot/app/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final mobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (mobile) {
    // Full screen in any orientation. Landscape fills the screen; upright
    // shows the play area as a centred band (see PlayBand).
    unawaited(SystemChrome.setPreferredOrientations(DeviceOrientation.values));
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
  }
  runApp(const ProviderScope(child: CurveShotApp()));
}
