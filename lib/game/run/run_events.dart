/// Things that happened in the sim that the presentation layer reacts to.
enum RunEventType {
  /// Gravity flipped.
  flip,

  /// A bad guy was killed.
  badKill,

  /// A good guy was hit.
  goodHit,

  /// A prop was broken.
  propBreak,

  /// A shield orb was caught. [RunEvent.value] holds the points awarded:
  /// 0 when it restored a shield, more when every shield was already full.
  shieldPickup,

  /// An obstacle cost a shield.
  obstacleHit,

  /// The combo multiplier went up.
  comboUp,

  /// A distance milestone was passed.
  milestone,

  /// The bullet skimmed past an obstacle.
  nearMiss,
}

/// One event. Pooled inside [RunEvents]; never kept by readers.
class RunEvent {
  /// Creates an empty event.
  new();

  /// What happened.
  RunEventType type = RunEventType.flip;

  /// Where it happened.
  double x = 0;

  /// Where it happened.
  double y = 0;

  /// Points, combo level or milestone number.
  int value = 0;

  /// Index of the actor kind involved, if any.
  int actorKind = 0;

  /// True when the actor stood on the ceiling.
  bool onCeiling = false;
}

/// A fixed-size queue of events, refilled every frame without allocating.
class RunEvents {
  /// Creates the queue.
  new() {
    for (var i = 0; i < capacity; i++) {
      _items.add(RunEvent());
    }
  }

  /// Most events kept between drains.
  static const int capacity = 64;

  final List<RunEvent> _items = [];
  int _count = 0;

  /// Number of queued events.
  int get length => _count;

  /// The queued event at [i].
  RunEvent operator [](int i) => _items[i];

  /// Queues an event and returns it to fill in. Drops it when full.
  RunEvent? push(RunEventType type, double x, double y, [int value = 0]) {
    if (_count >= capacity) return null;
    return _items[_count++]
      ..type = type
      ..x = x
      ..y = y
      ..value = value
      ..actorKind = 0
      ..onCeiling = false;
  }

  /// Forgets every queued event.
  void clear() => _count = 0;
}
