import 'dart:async';

import 'package:curveshot/app/app.dart';
import 'package:curveshot/wrteam_intro/studio_intro.dart';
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
  // Parse the studio logo while the native launch screen is still up.
  StudioIntro.precache();
  // The WRTeam Games intro plays over the app while it loads, then the
  // game's own splash (GameSplash), then the title screen.
  runApp(const ProviderScope(child: StudioIntro(child: CurveShotApp())));
}
