import 'package:flutter/material.dart';

/// Responsive Design Utilities
///
/// Provides helper methods for building responsive UIs that adapt to different
/// screen sizes, orientations, and device types.

class ResponsiveBreakpoints {
  /// Extra small: 0-320px (small phones)
  static const xs = 0.0;

  /// Small: 320-480px (phones)
  static const sm = 320.0;

  /// Medium: 480-600px (large phones, small tablets)
  static const md = 480.0;

  /// Large: 600-900px (tablets)
  static const lg = 600.0;

  /// Extra large: 900-1200px (large tablets)
  static const xl = 900.0;

  /// XXL: 1200px+ (desktops)
  static const xxl = 1200.0;
}

class ResponsiveHelper {
  final BuildContext context;

  ResponsiveHelper(this.context);

  /// Screen width in logical pixels
  double get width => MediaQuery.of(context).size.width;

  /// Screen height in logical pixels
  double get height => MediaQuery.of(context).size.height;

  /// Device pixel ratio
  double get devicePixelRatio => MediaQuery.of(context).devicePixelRatio;

  /// Text scale factor (for accessibility)
  TextScaler get textScaler => MediaQuery.of(context).textScaler;

  /// Safe area padding (notches, status bar, etc.)
  EdgeInsets get safeAreaPadding => MediaQuery.of(context).padding;

  /// Safe area view insets
  EdgeInsets get viewInsets => MediaQuery.of(context).viewInsets;

  /// True if device is in landscape orientation
  bool get isLandscape => MediaQuery.of(context).orientation == Orientation.landscape;

  /// True if device is in portrait orientation
  bool get isPortrait => MediaQuery.of(context).orientation == Orientation.portrait;

  // ============================================================
  // DEVICE TYPE DETECTION
  // ============================================================

  /// True if extra small device (< 320px)
  bool get isXs => width < ResponsiveBreakpoints.sm;

  /// True if small device (320-480px)
  bool get isSm => width >= ResponsiveBreakpoints.sm && width < ResponsiveBreakpoints.md;

  /// True if medium device (480-600px)
  bool get isMd => width >= ResponsiveBreakpoints.md && width < ResponsiveBreakpoints.lg;

  /// True if large device (600-900px)
  bool get isLg => width >= ResponsiveBreakpoints.lg && width < ResponsiveBreakpoints.xl;

  /// True if extra large device (900-1200px)
  bool get isXl => width >= ResponsiveBreakpoints.xl && width < ResponsiveBreakpoints.xxl;

  /// True if XXL device (1200px+)
  bool get isXxl => width >= ResponsiveBreakpoints.xxl;

  // ============================================================
  // DEVICE CATEGORY
  // ============================================================

  /// Device category: phone, tablet, or desktop
  DeviceType get deviceType {
    if (width < 600) return DeviceType.phone;
    if (width < 1200) return DeviceType.tablet;
    return DeviceType.desktop;
  }

  /// True if device is a phone
  bool get isPhone => deviceType == DeviceType.phone;

  /// True if device is a tablet
  bool get isTablet => deviceType == DeviceType.tablet;

  /// True if device is a desktop
  bool get isDesktop => deviceType == DeviceType.desktop;

  // ============================================================
  // RESPONSIVE SIZING
  // ============================================================

  /// Get value based on screen width
  /// Example: responsive(sm: 12, md: 16, lg: 20)
  T responsive<T>({
    T? xs,
    T? sm,
    T? md,
    T? lg,
    T? xl,
    T? xxl,
    required T defaultValue,
  }) {
    if (isXxl && xxl != null) return xxl;
    if (isXl && xl != null) return xl;
    if (isLg && lg != null) return lg;
    if (isMd && md != null) return md;
    if (isSm && sm != null) return sm;
    if (isXs && xs != null) return xs;
    return defaultValue;
  }

  /// Get responsive dimension (width, margin, padding)
  double responsiveDimen({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? xxl,
    required double defaultValue,
  }) {
    return responsive<double>(
      xs: xs,
      sm: sm,
      md: md,
      lg: lg,
      xl: xl,
      xxl: xxl,
      defaultValue: defaultValue,
    );
  }

  /// Get percentage of screen width
  double percentWidth(double percent) => width * (percent / 100);

  /// Get percentage of screen height
  double percentHeight(double percent) => height * (percent / 100);

  // ============================================================
  // RESPONSIVE PADDING & MARGINS
  // ============================================================

  /// Responsive horizontal padding
  double get horizontalPadding {
    if (isPhone) return 16;
    if (isTablet) return 24;
    return 32;
  }

  /// Responsive vertical padding
  double get verticalPadding {
    if (isPhone) return 16;
    if (isTablet) return 20;
    return 24;
  }

  /// Responsive padding
  EdgeInsets get responsivePadding => EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      );

  /// Responsive margin
  EdgeInsets get responsiveMargin => EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      );

  // ============================================================
  // RESPONSIVE GRID
  // ============================================================

  /// Number of columns for grid layout
  int get gridColumns {
    if (isPhone) return 2;
    if (isTablet) return 3;
    return 4;
  }

  /// Responsive grid cross-axis spacing
  double get gridSpacing {
    if (isPhone) return 12;
    if (isTablet) return 16;
    return 20;
  }

  // ============================================================
  // RESPONSIVE TEXT
  // ============================================================

  /// Scale text based on screen size
  double scaleText(double baseSize) {
    final scale = width / 375; // iPhone baseline
    return baseSize * scale;
  }

  /// Get responsive font size
  double responsiveFontSize({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? xxl,
    required double defaultSize,
  }) {
    return responsiveDimen(
      xs: xs,
      sm: sm,
      md: md,
      lg: lg,
      xl: xl,
      xxl: xxl,
      defaultValue: defaultSize,
    );
  }

  // ============================================================
  // RESPONSIVE TOUCH TARGETS
  // ============================================================

  /// Minimum touch target size (48dp recommended)
  double get minTouchTarget => 48;

  /// Responsive button height
  double get buttonHeight {
    if (isPhone) return 48;
    if (isTablet) return 52;
    return 56;
  }

  /// Responsive input height
  double get inputHeight {
    if (isPhone) return 48;
    if (isTablet) return 50;
    return 52;
  }

  // ============================================================
  // RESPONSIVE LAYOUT
  // ============================================================

  /// Max content width for desktop layouts
  double get maxContentWidth {
    if (isDesktop) return 1200;
    if (isTablet) return 900;
    return double.infinity;
  }

  /// Responsive list item height
  double get listItemHeight {
    if (isPhone) return 60;
    if (isTablet) return 70;
    return 80;
  }

  /// Number of visible items without scroll
  int visibleItemsWithoutScroll(double itemHeight) {
    final availableHeight = height - 200; // Account for app bar, bottom nav, etc.
    return (availableHeight / itemHeight).floor();
  }

  // ============================================================
  // HELPER METHODS
  // ============================================================

  /// Use different widget based on screen size
  Widget responsiveWidget({
    Widget? xsWidget,
    Widget? smWidget,
    Widget? mdWidget,
    Widget? lgWidget,
    Widget? xlWidget,
    Widget? xxlWidget,
    required Widget defaultWidget,
  }) {
    if (isXxl && xxlWidget != null) return xxlWidget;
    if (isXl && xlWidget != null) return xlWidget;
    if (isLg && lgWidget != null) return lgWidget;
    if (isMd && mdWidget != null) return mdWidget;
    if (isSm && smWidget != null) return smWidget;
    if (isXs && xsWidget != null) return xsWidget;
    return defaultWidget;
  }

  /// Check if device can fit multiple columns
  bool canFitColumns(int columnCount, double columnWidth) {
    return width >= (columnCount * columnWidth);
  }

  /// Get animation duration based on device type
  Duration get animationDuration {
    if (isDesktop) return const Duration(milliseconds: 300);
    return const Duration(milliseconds: 200);
  }

  /// Get animation curve
  Curve get animationCurve => Curves.easeOutCubic;
}

/// Device type enumeration
enum DeviceType {
  phone,
  tablet,
  desktop,
}

/// Extension for easier access to ResponsiveHelper
extension ResponsiveExtension on BuildContext {
  /// Get responsive helper for this context
  ResponsiveHelper get responsive => ResponsiveHelper(this);

  /// Shorthand for responsive width
  double get screenWidth => MediaQuery.of(this).size.width;

  /// Shorthand for responsive height
  double get screenHeight => MediaQuery.of(this).size.height;

  /// Shorthand for device type
  DeviceType get deviceType => responsive.deviceType;

  /// Shorthand for is phone
  bool get isPhone => responsive.isPhone;

  /// Shorthand for is tablet
  bool get isTablet => responsive.isTablet;

  /// Shorthand for is desktop
  bool get isDesktop => responsive.isDesktop;

  /// Shorthand for is landscape
  bool get isLandscape => responsive.isLandscape;

  /// Shorthand for is portrait
  bool get isPortrait => responsive.isPortrait;
}
