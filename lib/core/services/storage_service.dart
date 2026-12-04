/// Storage Service Interface
///
/// Handles local persistent storage (SharedPreferences, SQLite, etc.).
/// This is a foundational service that will be extended during Phase 4 (Production Features).
///
/// Current Status: Stub for future implementation
/// Next Phase: Add caching, offline support, data persistence

abstract class StorageService {
  /// Save a string value
  Future<bool> saveString(String key, String value);

  /// Retrieve a string value
  Future<String?> getString(String key);

  /// Save an integer value
  Future<bool> saveInt(String key, int value);

  /// Retrieve an integer value
  Future<int?> getInt(String key);

  /// Save a boolean value
  Future<bool> saveBool(String key, bool value);

  /// Retrieve a boolean value
  Future<bool?> getBool(String key);

  /// Save a list of strings
  Future<bool> saveList(String key, List<String> values);

  /// Retrieve a list of strings
  Future<List<String>?> getList(String key);

  /// Delete a value
  Future<bool> delete(String key);

  /// Clear all stored data
  Future<bool> clear();

  /// Check if a key exists
  Future<bool> hasKey(String key);
}

/// Default implementation placeholder
class StorageServiceImpl implements StorageService {
  final Map<String, dynamic> _cache = {};

  @override
  Future<bool> saveString(String key, String value) async {
    _cache[key] = value;
    return true;
  }

  @override
  Future<String?> getString(String key) async => _cache[key] as String?;

  @override
  Future<bool> saveInt(String key, int value) async {
    _cache[key] = value;
    return true;
  }

  @override
  Future<int?> getInt(String key) async => _cache[key] as int?;

  @override
  Future<bool> saveBool(String key, bool value) async {
    _cache[key] = value;
    return true;
  }

  @override
  Future<bool?> getBool(String key) async => _cache[key] as bool?;

  @override
  Future<bool> saveList(String key, List<String> values) async {
    _cache[key] = values;
    return true;
  }

  @override
  Future<List<String>?> getList(String key) async {
    final value = _cache[key];
    if (value is List<String>) return value;
    return null;
  }

  @override
  Future<bool> delete(String key) async {
    _cache.remove(key);
    return true;
  }

  @override
  Future<bool> clear() async {
    _cache.clear();
    return true;
  }

  @override
  Future<bool> hasKey(String key) async => _cache.containsKey(key);
}
