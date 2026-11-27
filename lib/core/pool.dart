/// A generic object pool so gameplay never allocates during play.
class Pool<T> {
  /// Creates a pool that builds new objects with the given factory.
  /// [prefill] objects are created up front. The optional release callback
  /// resets an object when it is returned.
  new(this._create, {int prefill = 0, this._onRelease}) {
    for (var i = 0; i < prefill; i++) {
      _free.add(_create());
      _created++;
    }
  }

  final T Function() _create;
  final void Function(T)? _onRelease;
  final List<T> _free = [];
  int _created = 0;

  /// Objects waiting to be reused.
  int get freeCount => _free.length;

  /// Total objects ever created by this pool.
  int get createdCount => _created;

  /// Objects currently handed out.
  int get inUseCount => _created - _free.length;

  /// Returns a free object, creating one only if the pool is empty.
  T acquire() {
    if (_free.isNotEmpty) return _free.removeLast();
    _created++;
    return _create();
  }

  /// Returns [object] to the pool.
  void release(T object) {
    _onRelease?.call(object);
    _free.add(object);
  }
}
