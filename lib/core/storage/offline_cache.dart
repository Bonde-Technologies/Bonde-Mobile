import 'package:hive_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';

/// Key-value offline cache for API responses and lightweight state.
///
/// Storage-agnostic contract so feature layers can be tested against an
/// in-memory fake.
abstract interface class OfflineCache {
  /// Opens the underlying store. Safe to call multiple times.
  Future<void> init();

  Future<T?> read<T>(String key);
  Future<void> write<T>(String key, T value);
  Future<void> delete(String key);
  Future<void> clear();
}

/// Hive-backed [OfflineCache].
///
/// A single box holds typed values (primitives, `List`, `Map`). JSON payloads
/// are stored as `List`/`Map` and re-encoded by the caller — the raw bytes
/// stay out of the box.
@LazySingleton(as: OfflineCache)
class HiveOfflineCache implements OfflineCache {
  HiveOfflineCache()
    : _initialize = Hive.initFlutter,
      _openBox = (() => Hive.openBox<dynamic>(_boxName));

  HiveOfflineCache.forTesting(this._initialize, this._openBox);

  static const String _boxName = 'bonde_cache';

  final Future<void> Function() _initialize;
  final Future<Box<dynamic>> Function() _openBox;
  Box<dynamic>? _box;
  Future<void>? _initializing;

  @override
  Future<void> init() async {
    if (_box != null) return;
    await (_initializing ??= _init().whenComplete(() => _initializing = null));
  }

  Future<void> _init() async {
    await _initialize();
    _box = await _openBox();
  }

  Future<Box<dynamic>> _getBox() async {
    await init();
    return _box!;
  }

  @override
  Future<T?> read<T>(String key) async {
    final box = await _getBox();
    final value = box.get(key);
    return value is T ? value : null;
  }

  @override
  Future<void> write<T>(String key, T value) async {
    final box = await _getBox();
    await box.put(key, value);
  }

  @override
  Future<void> delete(String key) async {
    final box = await _getBox();
    await box.delete(key);
  }

  @override
  Future<void> clear() async {
    final box = await _getBox();
    await box.clear();
  }
}
