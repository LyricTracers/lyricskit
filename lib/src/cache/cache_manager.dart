import 'package:persistent_cache_flutter/persistent_cache_flutter.dart';

class CacheManager {
  static CacheManager? _instance;

  late final PersistentApiCache<Map<String, dynamic>> _cache;
  bool _initialized = false;
  bool _initializing = false;

  CacheManager._internal() {
    _cache = PersistentApiCache<Map<String, dynamic>>(
      'lyrics_cache',
      options: const CacheOptions(
        enabled: true,
        defaultDuration: Duration(days: 365),
      ),
    );
  }

  static CacheManager get instance {
    _instance ??= CacheManager._internal();
    return _instance!;
  }

  Future<void> init() async {
    if (_initialized || _initializing) {
      return;
    }
    _initializing = true;
    try {
      await _cache.init();
      _initialized = true;
    } finally {
      _initializing = false;
    }
  }

  bool get isInitialized => _initialized;

  PersistentApiCache<Map<String, dynamic>> get cache => _cache;

  Future<void> clearCache() async {
    if (!isInitialized) {
      await init();
    }
    await _cache.clear();
  }
}
