/// Useful extension methods on built-in types.
///
/// These extensions provide convenient helper methods for common operations
/// on String, DateTime, num, and other types.

import 'package:flutter/material.dart';

// ============================================================
// STRING EXTENSIONS
// ============================================================

extension StringExtensions on String {
  /// Capitalize the first letter
  String get capitalized => isEmpty ? this : '${this[0].toUpperCase()}${substring(1).toLowerCase()}';

  /// Title case (capitalize each word)
  String get titleCase => split(' ').map((word) => word.capitalized).join(' ');

  /// Check if string is a valid email
  bool get isEmail {
    const pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$';
    return RegExp(pattern).hasMatch(this);
  }

  /// Check if string is numeric
  bool get isNumeric => double.tryParse(this) != null;

  /// Remove all whitespace
  String get removeWhitespace => replaceAll(RegExp(r'\s+'), '');

  /// Truncate string to maxLength with ellipsis
  String truncate(int maxLength, {String suffix = '...'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength - suffix.length)}$suffix';
  }

  /// Check if string contains only letters
  bool get isAlpha => RegExp(r'^[a-zA-Z]+$').hasMatch(this);

  /// Check if string contains only alphanumeric characters
  bool get isAlphaNumeric => RegExp(r'^[a-zA-Z0-9]+$').hasMatch(this);

  /// First N characters
  String first(int n) => substring(0, (n < length ? n : length).clamp(0, length));

  /// Last N characters
  String last(int n) {
    if (n >= length) return this;
    return substring(length - n);
  }

  /// Reverse string
  String get reversed => split('').reversed.join('');

  /// Repeat string N times
  String repeat(int times) => List.filled(times, this).join('');
}

// ============================================================
// DATETIME EXTENSIONS
// ============================================================

extension DateTimeExtensions on DateTime {
  /// Check if date is today
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }

  /// Check if date is yesterday
  bool get isYesterday {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return year == yesterday.year && month == yesterday.month && day == yesterday.day;
  }

  /// Check if date is tomorrow
  bool get isTomorrow {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return year == tomorrow.year && month == tomorrow.month && day == tomorrow.day;
  }

  /// Human-readable time ago (e.g., "2 hours ago")
  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(this);

    if (diff.inSeconds < 60) {
      return 'now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return 'yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else if (diff.inDays < 30) {
      final weeks = (diff.inDays / 7).floor();
      return '${weeks}w ago';
    } else if (diff.inDays < 365) {
      final months = (diff.inDays / 30).floor();
      return '${months}mo ago';
    } else {
      final years = (diff.inDays / 365).floor();
      return '${years}y ago';
    }
  }

  /// Formatted date string (MM/DD/YYYY)
  String get formatted => '$month/$day/$year';

  /// Formatted date and time (MM/DD/YYYY HH:mm)
  String get formattedWithTime => '$formatted ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Check if date is in the past
  bool get isPast => isBefore(DateTime.now());

  /// Check if date is in the future
  bool get isFuture => isAfter(DateTime.now());

  /// Add days to date
  DateTime addDays(int days) => add(Duration(days: days));

  /// Subtract days from date
  DateTime subtractDays(int days) => subtract(Duration(days: days));

  /// Start of day (00:00:00)
  DateTime get startOfDay => DateTime(year, month, day);

  /// End of day (23:59:59)
  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59);
}

// ============================================================
// NUM EXTENSIONS
// ============================================================

extension NumExtensions on num {
  /// Convert to duration
  Duration get milliseconds => Duration(milliseconds: toInt());
  Duration get seconds => Duration(seconds: toInt());
  Duration get minutes => Duration(minutes: toInt());
  Duration get hours => Duration(hours: toInt());
  Duration get days => Duration(days: toInt());

  /// Format as currency (USD)
  String get asCurrency => '\$${toStringAsFixed(2)}';

  /// Format as percentage
  String get asPercentage => '${(this * 100).toStringAsFixed(0)}%';

  /// Check if number is even
  bool get isEven => toInt() % 2 == 0;

  /// Check if number is odd
  bool get isOdd => toInt() % 2 != 0;

  /// Absolute value
  num get abs => this < 0 ? -this : this;

  /// Square the number
  num get squared => this * this;

  /// Cube the number
  num get cubed => this * this * this;

  /// Clamp value between min and max
  num clamp(num min, num max) {
    if (this < min) return min;
    if (this > max) return max;
    return this;
  }
}

// ============================================================
// LIST EXTENSIONS
// ============================================================

extension ListExtensions<T> on List<T> {
  /// Get first element or null
  T? get firstOrNull => isEmpty ? null : first;

  /// Get last element or null
  T? get lastOrNull => isEmpty ? null : last;

  /// Chunk list into smaller lists
  List<List<T>> chunk(int size) {
    final chunks = <List<T>>[];
    for (var i = 0; i < length; i += size) {
      chunks.add(sublist(i, i + size > length ? length : i + size));
    }
    return chunks;
  }

  /// Remove duplicates
  List<T> get unique => toSet().toList();

  /// Reverse list (non-mutating)
  List<T> get reversedList => List.from(this)..sort((a, b) => 0);

  /// Check if list contains all items from another list
  bool containsAll(List<T> items) => items.every((item) => contains(item));

  /// Join list elements with separator and last separator
  String joinWithAnd(String separator, {String and = 'and'}) {
    if (isEmpty) return '';
    if (length == 1) return first.toString();
    final allButLast = sublist(0, length - 1).join('$separator ');
    return '$allButLast $and ${last.toString()}';
  }

  /// Shuffle list (non-mutating)
  List<T> get shuffled => List.from(this)..shuffle();
}

// ============================================================
// DURATION EXTENSIONS
// ============================================================

extension DurationExtensions on Duration {
  /// Convert to human-readable string
  String get formatted {
    final seconds = inSeconds % 60;
    final minutes = inMinutes % 60;
    final hours = inHours;

    final parts = <String>[];
    if (hours > 0) parts.add('${hours}h');
    if (minutes > 0) parts.add('${minutes}m');
    if (seconds > 0 || parts.isEmpty) parts.add('${seconds}s');

    return parts.join(' ');
  }
}

// ============================================================
// COLOR EXTENSIONS
// ============================================================

extension ColorExtensions on Color {
  /// Convert color to hex string
  String get hex {
    final argb = toARGB32();
    final r = ((argb >> 16) & 255).toRadixString(16).padLeft(2, '0');
    final g = ((argb >> 8) & 255).toRadixString(16).padLeft(2, '0');
    final b = (argb & 255).toRadixString(16).padLeft(2, '0');
    final a = ((argb >> 24) & 255).toRadixString(16).padLeft(2, '0');
    return '#$a$r$g$b';
  }

  /// Check if color is dark
  bool get isDark {
    final luminance = computeLuminance();
    return luminance < 0.5;
  }

  /// Check if color is light
  bool get isLight => !isDark;
}
