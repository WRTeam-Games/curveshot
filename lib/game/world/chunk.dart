import 'dart:typed_data';

import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// One slice of the level, about 1.5 screens wide. Pooled and reused.
///
/// Holds its obstacles and the stretch of the safe path that runs through
/// it (plus a margin on each side, shared with the neighbouring chunks).
class Chunk {
  /// Creates an empty chunk.
  new();

  /// Most safe-path samples a chunk can hold.
  static const int pathCapacity = 1400;

  /// Position of this chunk in the run, from 0.
  int index = 0;

  /// Left edge in world units.
  double startX = 0;

  /// Right edge in world units.
  double endX = 0;

  /// Clearance the generator used for this chunk.
  double clearance = 0;

  /// Obstacles placed in this chunk.
  final List<Obstacle> obstacles = [];

  /// Stickmen and props placed in this chunk.
  final List<Actor> actors = [];

  /// Names of the patterns used, in order (debug overlay and tests).
  final List<String> patterns = [];

  /// Safe path samples (bullet centre), sorted by x.
  final Float64List pathX = Float64List(pathCapacity);

  /// Safe path samples (bullet centre).
  final Float64List pathY = Float64List(pathCapacity);

  /// Lowest y of the safe path and its slightly mistimed copies at each
  /// sample (see `SafePathSimulator`).
  final Float64List pathLo = Float64List(pathCapacity);

  /// Highest y of the safe path and its slightly mistimed copies.
  final Float64List pathHi = Float64List(pathCapacity);

  /// Number of valid samples in [pathX] and [pathY].
  int pathCount = 0;

  /// Global sim steps at which the safe path flipped gravity inside this
  /// chunk. Replaying them from the start of a run follows the safe path.
  final List<int> flipSteps = [];

  /// Index of the first path sample with x at or after [x].
  int lowerBound(double x) {
    var lo = 0;
    var hi = pathCount;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (pathX[mid] < x) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }
}
