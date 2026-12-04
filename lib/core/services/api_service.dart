/// API Service Interface
///
/// Handles all HTTP requests to the backend.
/// This is a foundational service that will be extended during Phase 4 (Production Features).
///
/// Current Status: Stub for future implementation
/// Next Phase: Add comprehensive error handling and request/response formatting

abstract class ApiService {
  /// Initialize API client with base URL and authentication
  Future<void> initialize(String baseUrl, {String? apiKey});

  /// Make a GET request
  Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? headers});

  /// Make a POST request
  Future<Map<String, dynamic>> post(
    String endpoint, {
    required dynamic body,
    Map<String, String>? headers,
  });

  /// Make a PUT request
  Future<Map<String, dynamic>> put(
    String endpoint, {
    required dynamic body,
    Map<String, String>? headers,
  });

  /// Make a DELETE request
  Future<Map<String, dynamic>> delete(String endpoint, {Map<String, String>? headers});

  /// Check if the client is initialized
  bool get isInitialized;

  /// Get current authorization token
  String? get authToken;
}

/// Default implementation placeholder
class ApiServiceImpl implements ApiService {
  String? _baseUrl;
  String? _apiKey;

  @override
  Future<void> initialize(String baseUrl, {String? apiKey}) async {
    _baseUrl = baseUrl;
    _apiKey = apiKey;
  }

  @override
  Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? headers}) async {
    // TODO: Implement HTTP GET
    throw UnimplementedError('GET requests not yet implemented');
  }

  @override
  Future<Map<String, dynamic>> post(
    String endpoint, {
    required dynamic body,
    Map<String, String>? headers,
  }) async {
    // TODO: Implement HTTP POST
    throw UnimplementedError('POST requests not yet implemented');
  }

  @override
  Future<Map<String, dynamic>> put(
    String endpoint, {
    required dynamic body,
    Map<String, String>? headers,
  }) async {
    // TODO: Implement HTTP PUT
    throw UnimplementedError('PUT requests not yet implemented');
  }

  @override
  Future<Map<String, dynamic>> delete(String endpoint, {Map<String, String>? headers}) async {
    // TODO: Implement HTTP DELETE
    throw UnimplementedError('DELETE requests not yet implemented');
  }

  @override
  bool get isInitialized => _baseUrl != null;

  @override
  String? get authToken => _apiKey;
}
