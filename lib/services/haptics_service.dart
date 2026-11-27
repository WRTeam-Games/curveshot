import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Short vibrations on phones and tablets. Does nothing elsewhere.
class HapticsService {
  /// Creates the service.
  const new();

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// A light tap (kills, props).
  void light({required bool enabled}) {
    if (enabled && _supported) unawaited(HapticFeedback.lightImpact());
  }

  /// A heavy thump (shield lost).
  void heavy({required bool enabled}) {
    if (enabled && _supported) unawaited(HapticFeedback.heavyImpact());
  }
}
