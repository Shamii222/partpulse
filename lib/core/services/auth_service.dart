/// Authentication Service Interface
///
/// Handles user authentication, token management, and session lifecycle.
/// This is a foundational service that will be extended during Phase 4 (Production Features).
///
/// Current Status: Stub for future implementation
/// Next Phase: Add OAuth, JWT handling, session management

abstract class AuthService {
  /// Check if user is currently authenticated
  Future<bool> isAuthenticated();

  /// Get current user ID
  Future<String?> getCurrentUserId();

  /// Get current auth token
  Future<String?> getToken();

  /// Sign out current user
  Future<void> signOut();

  /// Refresh authentication token
  Future<bool> refreshToken();

  /// Check if token is expired
  bool isTokenExpired();
}

/// Default implementation placeholder
class AuthServiceImpl implements AuthService {
  String? _userId;
  String? _token;
  DateTime? _tokenExpiry;

  @override
  Future<bool> isAuthenticated() async {
    if (_token == null) return false;
    if (isTokenExpired()) {
      await signOut();
      return false;
    }
    return true;
  }

  @override
  Future<String?> getCurrentUserId() async => _userId;

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> signOut() async {
    _userId = null;
    _token = null;
    _tokenExpiry = null;
  }

  @override
  Future<bool> refreshToken() async {
    // TODO: Implement token refresh
    throw UnimplementedError('Token refresh not yet implemented');
  }

  @override
  bool isTokenExpired() {
    if (_tokenExpiry == null) return true;
    return DateTime.now().isAfter(_tokenExpiry!);
  }
}
