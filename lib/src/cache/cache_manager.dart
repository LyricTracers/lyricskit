import 'package:persistent_cache_flutter/persistent_cache_flutter.dart';

class CacheManager {
  static CacheManager? _instance;

  late final PersistentApiCache<Map<String, dynamic>> _cache;
  bool _initialized = false;
  bool _initializing = false;

  CacheManager._internal() {
    _cache = PersistentApiCache<Map<String, dynamic>>('lyrics_cache',
        options: const CacheOptions(
          enabled: true,
          defaultDuration: Duration(days: 365),
        ),
        backend: CacheStorageBackend.file);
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

  Future<void> clearCache() async {
    await init();
    await _cache.clear();
  }

  Future<Map<String, dynamic>?> get(String key) async {
    await init();
    return await _cache.get(key);
  }

  Future<void> set(
    String key,
    Map<String, dynamic> data, {
    Duration? duration,
    bool permanent = false,
    String? group,
  }) async {
    await init();
    await _cache.set(
      key,
      data,
      duration: duration,
      permanent: permanent,
      group: group,
    );
  }

  Future<void> delete(String key) async {
    await init();
    await _cache.delete(key);
  }

  Future<bool> has(String key) async {
    await init();
    return await _cache.has(key);
  }

  List<String> getCacheKeysInGroup(String group) {
    print('getCacheKeysInGroup');
    if (!_initialized) {
      return [];
    }
    print('getCacheKeysInGroup: ${_cache.getCacheKeysInGroup(group)}');
    return _cache.getCacheKeysInGroup(group);
  }

  Future<void> clearGroup(String group) async {
    await init();
    await _cache.clearGroup(group);
  }

  List<String> getAllGroupKeys() {
    print('getAllGroupKeys');
    if (!_initialized) {
      return [];
    }
    print('getAllGroupKeys: ${_cache.getAllGroupKeys()}');
    return _cache.getAllGroupKeys();
  }

  String? getGroupKeyByCacheKey(String cacheKey) {
    return _cache.getGroupKeyByCacheKey(cacheKey);
  }

  Future<Map<String, Map<String, dynamic>>> getGroupDataByCacheKey(
    String cacheKey,
  ) async {
    await init();
    return await _cache.getGroupDataByCacheKey(cacheKey);
  }
}
