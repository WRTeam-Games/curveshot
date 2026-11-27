/// A small seeded random number generator (xorshift32).
///
/// Unlike `dart:math`'s `Random`, this produces the same sequence on every
/// platform (VM, JS and Wasm), so a run seed always builds the same level.
class SeededRng {
  /// Creates a generator from [seed]. Any int is valid, including 0.
  new(this.seed) : _state = _mix(seed);

  /// The seed this generator was created with.
  final int seed;

  int _state;

  static const int _mask = 0xFFFFFFFF;

  static int _mix(int seed) {
    var s = seed & _mask;
    s = ((s ^ 0x9E3779B9) * 0x85EB) & _mask;
    s ^= s >> 13;
    return s == 0 ? 0x6D2B79F5 : s;
  }

  /// Next raw 32-bit unsigned value.
  int nextUint32() {
    var x = _state;
    x ^= (x << 13) & _mask;
    x ^= x >> 17;
    x ^= (x << 5) & _mask;
    return _state = x & _mask;
  }

  /// Uniform double in `[0, 1)`.
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Uniform double in `[min, max)`.
  double range(double min, double max) => min + (max - min) * nextDouble();

  /// Uniform int in `[0, max)`. [max] must be positive.
  int nextInt(int max) => (nextDouble() * max).floor();

  /// True with probability [p].
  bool chance(double p) => nextDouble() < p;

  /// Either -1 or 1 with equal probability.
  int sign() => nextUint32().isEven ? 1 : -1;
}
