import 'package:flutter/material.dart';

/// Error Handler Service
///
/// Centralized error handling, classification, and user-friendly messaging.
/// Handles network errors, timeouts, server errors, and validation errors.

class ErrorHandler {
  /// Error type enumeration
  static const String networkError = 'NETWORK_ERROR';
  static const String timeoutError = 'TIMEOUT_ERROR';
  static const String unauthorizedError = 'UNAUTHORIZED_ERROR';
  static const String forbiddenError = 'FORBIDDEN_ERROR';
  static const String notFoundError = 'NOT_FOUND_ERROR';
  static const String serverError = 'SERVER_ERROR';
  static const String validationError = 'VALIDATION_ERROR';
  static const String unknownError = 'UNKNOWN_ERROR';

  /// Classify error type from exception
  static String classifyError(dynamic error) {
    if (error is TimeoutException) {
      return timeoutError;
    }
    if (error is NetworkException) {
      return networkError;
    }
    if (error is UnauthorizedException) {
      return unauthorizedError;
    }
    if (error is ForbiddenException) {
      return forbiddenError;
    }
    if (error is NotFoundException) {
      return notFoundError;
    }
    if (error is ServerException) {
      return serverError;
    }
    if (error is ValidationException) {
      return validationError;
    }
    return unknownError;
  }

  /// Get user-friendly error message
  static String getErrorMessage(String errorType, {String? code, String? message}) {
    switch (errorType) {
      case networkError:
        return 'No internet connection. Please check your network and try again.';
      case timeoutError:
        return 'Request timed out. Please try again.';
      case unauthorizedError:
        return 'Your session has expired. Please sign in again.';
      case forbiddenError:
        return 'You do not have permission to perform this action.';
      case notFoundError:
        return 'The requested resource was not found.';
      case serverError:
        return 'Server error (${code ?? 'unknown'}). Please try again later.';
      case validationError:
        return message ?? 'Please check your input and try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  /// Get error icon
  static IconData getErrorIcon(String errorType) {
    switch (errorType) {
      case networkError:
        return Icons.wifi_off_rounded;
      case timeoutError:
        return Icons.schedule_rounded;
      case unauthorizedError:
        return Icons.lock_outline_rounded;
      case forbiddenError:
        return Icons.block_rounded;
      case notFoundError:
        return Icons.search_off_rounded;
      case serverError:
        return Icons.cloud_off_rounded;
      case validationError:
        return Icons.error_outline_rounded;
      default:
        return Icons.error_rounded;
    }
  }

  /// Check if error is retryable
  static bool isRetryable(String errorType) {
    return [
      networkError,
      timeoutError,
      serverError,
    ].contains(errorType);
  }

  /// Format error for logging
  static String formatForLogging(String errorType, {String? message, String? code, StackTrace? stackTrace}) {
    final buffer = StringBuffer();
    buffer.writeln('[$errorType]');
    if (message != null) buffer.writeln('Message: $message');
    if (code != null) buffer.writeln('Code: $code');
    if (stackTrace != null) buffer.writeln('StackTrace:\n$stackTrace');
    return buffer.toString();
  }
}

/// Custom Exception Classes

class NetworkException implements Exception {
  final String message;
  final dynamic originalError;

  NetworkException(this.message, [this.originalError]);

  @override
  String toString() => message;
}

class TimeoutException implements Exception {
  final String message;
  final Duration timeout;

  TimeoutException(this.message, this.timeout);

  @override
  String toString() => message;
}

class UnauthorizedException implements Exception {
  final String message;

  UnauthorizedException(this.message);

  @override
  String toString() => message;
}

class ForbiddenException implements Exception {
  final String message;

  ForbiddenException(this.message);

  @override
  String toString() => message;
}

class NotFoundException implements Exception {
  final String message;

  NotFoundException(this.message);

  @override
  String toString() => message;
}

class ServerException implements Exception {
  final String message;
  final int code;

  ServerException(this.message, this.code);

  @override
  String toString() => message;
}

class ValidationException implements Exception {
  final String message;
  final Map<String, String>? fieldErrors;

  ValidationException(this.message, [this.fieldErrors]);

  @override
  String toString() => message;
}

/// Error Result Wrapper
class Result<T> {
  final T? data;
  final String? error;
  final String? errorType;
  final bool isSuccess;

  Result.success(this.data)
      : error = null,
        errorType = null,
        isSuccess = true;

  Result.error(this.error, this.errorType)
      : data = null,
        isSuccess = false;

  /// Execute callback if success
  void onSuccess(Function(T) callback) {
    if (isSuccess && data != null) {
      callback(data as T);
    }
  }

  /// Execute callback if error
  void onError(Function(String?, String?) callback) {
    if (!isSuccess) {
      callback(error, errorType);
    }
  }

  /// Transform data if success
  Result<U> map<U>(U Function(T) transform) {
    if (isSuccess && data != null) {
      return Result.success(transform(data as T));
    }
    return Result.error(error, errorType);
  }
}

/// Try-Catch wrapper for async operations
Future<Result<T>> tryCatch<T>(
  Future<T> Function() operation, {
  String? context,
}) async {
  try {
    final result = await operation();
    return Result.success(result);
  } on UnauthorizedException catch (e) {
    return Result.error(
      e.message,
      ErrorHandler.unauthorizedError,
    );
  } on TimeoutException catch (e) {
    return Result.error(
      e.message,
      ErrorHandler.timeoutError,
    );
  } on NetworkException catch (e) {
    return Result.error(
      e.message,
      ErrorHandler.networkError,
    );
  } on ServerException catch (e) {
    return Result.error(
      e.message,
      ErrorHandler.serverError,
    );
  } on ValidationException catch (e) {
    return Result.error(
      e.message,
      ErrorHandler.validationError,
    );
  } catch (e) {
    return Result.error(
      'An unexpected error occurred: $e',
      ErrorHandler.unknownError,
    );
  }
}
