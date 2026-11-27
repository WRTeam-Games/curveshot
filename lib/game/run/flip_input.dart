import 'package:curveshot/core/tuning.dart';

/// Queues flip presses until the next simulation step can use them.
///
/// Presses that arrive while the sim is frozen (hit-stop) wait up to
/// [bufferTime] seconds, then are dropped.
class FlipInput {
  /// Creates an input queue.
  new({this.bufferTime = GameTuning.inputBufferTime});

  /// How long a press survives while the sim is blocked.
  final double bufferTime;

  int _pending = 0;
  double _age = 0;

  /// Presses waiting to be applied.
  int get pending => _pending;

  /// Records one press.
  void press() {
    if (_pending == 0) _age = 0;
    _pending++;
  }

  /// Called once per fixed step. Returns true when the bullet should flip
  /// this step. While [blocked], presses age and expire instead.
  bool consume(double dt, {bool blocked = false}) {
    if (_pending == 0) return false;
    if (blocked) {
      _age += dt;
      if (_age > bufferTime) clear();
      return false;
    }
    _pending--;
    _age = 0;
    return true;
  }

  /// Drops every pending press.
  void clear() {
    _pending = 0;
    _age = 0;
  }
}
