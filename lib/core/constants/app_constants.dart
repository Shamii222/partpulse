import 'package:flutter/material.dart';

/// Centralized spacing scale for consistent layouts across the app.
/// Never use hardcoded padding/margin values - always use these constants.
///
/// Example:
/// ```dart
/// padding: EdgeInsets.all(AppSpacing.md)  // ✅ Correct
/// margin: EdgeInsets.symmetric(
///   horizontal: AppSpacing.lg,
///   vertical: AppSpacing.md,
/// )
/// ```
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;      // Extra small
  static const double sm = 8.0;      // Small
  static const double md = 16.0;     // Medium (most common)
  static const double lg = 24.0;     // Large
  static const double xl = 32.0;     // Extra large
  static const double xxl = 48.0;    // Extra extra large
}

/// Border radius scale for consistent corner rounding.
/// Use these for all BorderRadius values in the app.
///
/// Example:
/// ```dart
/// borderRadius: BorderRadius.circular(AppRadius.md)
/// ```
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;      // Small buttons, small components
  static const double md = 12.0;     // Medium components (most common)
  static const double lg = 16.0;     // Large cards, modals
  static const double xl = 20.0;     // Extra large components, dialogs
  static const double full = 999.0;  // Fully rounded (pills, circles)
}

/// Typography scale - predefined text styles for the app.
/// Use these instead of hardcoding TextStyle everywhere.
///
/// Example:
/// ```dart
/// Text('Hello', style: AppTypography.title)
/// Text('Body text', style: AppTypography.body)
/// ```
class AppTypography {
  AppTypography._();

  /// Very small text for labels and captions
  static const TextStyle caption = TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    height: 1.33,
    letterSpacing: 0.4,
  );

  /// Small text for secondary info
  static const TextStyle captionBold = TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w600,
    height: 1.33,
    letterSpacing: 0.4,
  );

  /// Standard body text
  static const TextStyle body = TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.43,
    letterSpacing: 0.2,
  );

  /// Slightly larger body text
  static const TextStyle bodyMd = TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w400,
    height: 1.47,
    letterSpacing: 0.15,
  );

  /// Bold body text for emphasis
  static const TextStyle bodyBold = TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w600,
    height: 1.47,
    letterSpacing: 0.15,
  );

  /// Button and link text
  static const TextStyle button = TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w700,
    height: 1.47,
    letterSpacing: 0.15,
  );

  /// Section titles (medium size)
  static const TextStyle title = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: 0.1,
  );

  /// Larger section titles
  static const TextStyle titleLg = TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w700,
    height: 1.56,
    letterSpacing: -0.2,
  );

  /// Screen headings
  static const TextStyle heading = TextStyle(
    fontSize: 20.0,
    fontWeight: FontWeight.w700,
    height: 1.4,
    letterSpacing: -0.2,
  );

  /// Large page headings
  static const TextStyle headingLg = TextStyle(
    fontSize: 24.0,
    fontWeight: FontWeight.w800,
    height: 1.33,
    letterSpacing: -0.4,
  );

  /// Extra large headings (splash screen, etc.)
  static const TextStyle headingXl = TextStyle(
    fontSize: 28.0,
    fontWeight: FontWeight.w800,
    height: 1.28,
    letterSpacing: -0.5,
  );

  /// Error text styling
  static const TextStyle error = TextStyle(
    fontSize: 13.0,
    fontWeight: FontWeight.w500,
    height: 1.38,
    color: Color(0xFFE04545),
  );

  /// Helper/hint text styling
  static const TextStyle helper = TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    height: 1.33,
    color: Color(0xFF6B7280),
  );
}

/// Icon size scale for consistent icon sizing.
class AppIconSize {
  AppIconSize._();

  static const double xs = 16.0;     // Very small icons
  static const double sm = 20.0;     // Small icons (most common)
  static const double md = 24.0;     // Medium icons
  static const double lg = 32.0;     // Large icons
  static const double xl = 48.0;     // Extra large icons
}

/// Shadow definitions for elevation and depth
class AppShadow {
  AppShadow._();

  /// Subtle shadow for cards and surfaces
  static const BoxShadow soft = BoxShadow(
    color: Color(0x08000000),
    blurRadius: 8.0,
    offset: Offset(0, 2),
  );

  /// Medium shadow for elevated elements
  static const BoxShadow medium = BoxShadow(
    color: Color(0x12000000),
    blurRadius: 12.0,
    offset: Offset(0, 4),
  );

  /// Strong shadow for modals and overlays
  static const BoxShadow hard = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 20.0,
    offset: Offset(0, 8),
  );

  /// Shadow lists for common use cases
  static const List<BoxShadow> cardShadow = [soft];
  static const List<BoxShadow> modalShadow = [hard];
  static const List<BoxShadow> buttonShadow = [medium];
}

/// Animation durations for consistency
class AppDuration {
  AppDuration._();

  static const Duration immediate = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration verySlow = Duration(milliseconds: 700);
}

/// Common animation curves
class AppCurve {
  AppCurve._();

  static const Curve easeInOut = Curves.easeInOut;
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeIn = Curves.easeIn;
  static const Curve bounce = Curves.elasticOut;
}

/// Minimum touch target size (Material Design spec: 48x48dp)
class AppSize {
  AppSize._();

  static const double minTouchTarget = 48.0;
  static const double minButtonHeight = 52.0;
  static const double minInputHeight = 52.0;
  static const double appBarHeight = 56.0;
  static const double bottomNavHeight = 72.0;
}

/// Opacity values for consistent transparency
class AppOpacity {
  AppOpacity._();

  static const double disabled = 0.5;
  static const double hover = 0.08;
  static const double focus = 0.12;
  static const double overlay = 0.3;
  static const double divider = 0.06;
}

/// Maximum widths for content on large screens
class AppMaxWidth {
  AppMaxWidth._();

  static const double mobile = 600.0;
  static const double tablet = 900.0;
  static const double desktop = 1200.0;
}

/// Common Edge Insets for reuse
class AppEdgeInsets {
  AppEdgeInsets._();

  static const EdgeInsets none = EdgeInsets.zero;
  static const EdgeInsets xs = EdgeInsets.all(AppSpacing.xs);
  static const EdgeInsets sm = EdgeInsets.all(AppSpacing.sm);
  static const EdgeInsets md = EdgeInsets.all(AppSpacing.md);
  static const EdgeInsets lg = EdgeInsets.all(AppSpacing.lg);
  static const EdgeInsets xl = EdgeInsets.all(AppSpacing.xl);

  static const EdgeInsets horizontalMd = EdgeInsets.symmetric(horizontal: AppSpacing.md);
  static const EdgeInsets horizontalLg = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
  static const EdgeInsets verticalMd = EdgeInsets.symmetric(vertical: AppSpacing.md);
  static const EdgeInsets verticalLg = EdgeInsets.symmetric(vertical: AppSpacing.lg);

  static const EdgeInsets screenPadding = EdgeInsets.all(AppSpacing.md);
  static const EdgeInsets cardPadding = EdgeInsets.all(AppSpacing.md);
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
}

/// Border radius presets
class AppBorderRadius {
  AppBorderRadius._();

  static const BorderRadius sm = BorderRadius.all(Radius.circular(AppRadius.sm));
  static const BorderRadius md = BorderRadius.all(Radius.circular(AppRadius.md));
  static const BorderRadius lg = BorderRadius.all(Radius.circular(AppRadius.lg));
  static const BorderRadius xl = BorderRadius.all(Radius.circular(AppRadius.xl));
  static const BorderRadius full = BorderRadius.all(Radius.circular(AppRadius.full));
}
