import 'dart:math' as math;

import 'package:curveshot/core/tuning.dart';

/// Where the play area sits on a screen of `width` x `height` pixels.
///
/// Landscape screens get the full height and up to
/// [GameTuning.maxAspectRatio] of width (wider screens are letterboxed at
/// the sides). Tall screens (a phone held upright) get a centred band no
/// narrower than [GameTuning.minAspectRatio], with free space above and
/// below for the HUD and a tap hint. Plain Dart so it can be tested and
/// shared by the game and the widgets around it.
class PlayBand {
  /// Creates a band from its edges.
  const new(this.left, this.top, this.width, this.height);

  /// Computes the band for a screen size.
  factory fit(double width, double height) {
    if (width <= 0 || height <= 0) return const PlayBand(0, 0, 0, 0);
    final aspect = (width / height).clamp(
      GameTuning.minAspectRatio,
      GameTuning.maxAspectRatio,
    );
    final w = math.min(width, height * aspect);
    final h = w / aspect;
    return PlayBand((width - w) / 2, (height - h) / 2, w, h);
  }

  /// Left edge in pixels.
  final double left;

  /// Top edge in pixels.
  final double top;

  /// Width in pixels.
  final double width;

  /// Height in pixels.
  final double height;

  /// Bottom edge in pixels.
  double get bottom => top + height;

  /// Visible world width for this band.
  double get worldWidth =>
      height <= 0 ? 0 : GameTuning.worldHeight * width / height;

  /// True when there is free space above and below (a tall screen).
  bool get isPortrait => top > 1;
}
