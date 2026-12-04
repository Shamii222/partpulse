import 'package:flutter/material.dart';
import 'package:partpulse/core/utils/responsive.dart';

/// Base responsive screen widget
///
/// Provides a foundation for building responsive screens that adapt to different
/// screen sizes and orientations. Handles safe area, padding, and layout patterns.
///
/// Example:
/// ```dart
/// class MyScreen extends ResponsiveScreen {
///   @override
///   Widget buildMobile(BuildContext context) => MobileLayout();
///
///   @override
///   Widget buildTablet(BuildContext context) => TabletLayout();
///
///   @override
///   Widget buildDesktop(BuildContext context) => DesktopLayout();
/// }
/// ```
abstract class ResponsiveScreen extends StatelessWidget {
  final Color? backgroundColor;
  final bool safeArea;
  final bool resizeToAvoidBottomInset;

  const ResponsiveScreen({
    super.key,
    this.backgroundColor,
    this.safeArea = true,
    this.resizeToAvoidBottomInset = true,
  });

  /// Build widget for mobile (< 600px)
  Widget buildMobile(BuildContext context);

  /// Build widget for tablet (600-1200px)
  Widget buildTablet(BuildContext context) => buildMobile(context);

  /// Build widget for desktop (≥ 1200px)
  Widget buildDesktop(BuildContext context) => buildTablet(context);

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    final isTablet = context.isTablet;

    final content = isDesktop
        ? buildDesktop(context)
        : isTablet
            ? buildTablet(context)
            : buildMobile(context);

    return Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: safeArea ? SafeArea(child: content) : content,
    );
  }
}

/// Responsive layout helper widget
class ResponsiveLayout extends StatelessWidget {
  final Widget mobileLayout;
  final Widget? tabletLayout;
  final Widget? desktopLayout;

  const ResponsiveLayout({
    super.key,
    required this.mobileLayout,
    this.tabletLayout,
    this.desktopLayout,
  });

  @override
  Widget build(BuildContext context) {
    if (context.isDesktop && desktopLayout != null) {
      return desktopLayout!;
    } else if (context.isTablet && tabletLayout != null) {
      return tabletLayout!;
    } else {
      return mobileLayout;
    }
  }
}

/// Adaptive app bar that changes height based on screen size
class AdaptiveAppBar extends AppBar {
  AdaptiveAppBar({
    super.key,
    required BuildContext context,
    required String title,
    bool centerTitle = true,
    List<Widget>? actions,
    VoidCallback? onBackPressed,
    Widget? leading,
  }) : super(
    title: Text(
      title,
      style: Theme.of(context).appBarTheme.titleTextStyle,
    ),
    centerTitle: centerTitle,
    backgroundColor: Colors.transparent,
    elevation: 0,
    actions: actions,
    leading: leading ??
        (onBackPressed != null
            ? BackButton(onPressed: onBackPressed)
            : null),
  );
}

/// Adaptive grid builder that adjusts column count based on screen size
class AdaptiveGridView extends StatelessWidget {
  final List<Widget> children;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;
  final double childAspectRatio;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final int mobileColumns;
  final int tabletColumns;
  final int desktopColumns;

  const AdaptiveGridView({
    super.key,
    required this.children,
    this.physics,
    this.padding,
    this.childAspectRatio = 1.0,
    this.mainAxisSpacing = 16,
    this.crossAxisSpacing = 16,
    this.mobileColumns = 2,
    this.tabletColumns = 3,
    this.desktopColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    final columns = context.isDesktop
        ? desktopColumns
        : context.isTablet
            ? tabletColumns
            : mobileColumns;

    return GridView.count(
      crossAxisCount: columns,
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
      childAspectRatio: childAspectRatio,
      physics: physics,
      padding: padding,
      children: children,
    );
  }
}

/// Adaptive padding based on screen size
class AdaptivePadding extends StatelessWidget {
  final Widget child;
  final EdgeInsets mobilePadding;
  final EdgeInsets? tabletPadding;
  final EdgeInsets? desktopPadding;

  const AdaptivePadding({
    super.key,
    required this.child,
    required this.mobilePadding,
    this.tabletPadding,
    this.desktopPadding,
  });

  @override
  Widget build(BuildContext context) {
    final padding = context.isDesktop
        ? (desktopPadding ?? mobilePadding)
        : context.isTablet
            ? (tabletPadding ?? mobilePadding)
            : mobilePadding;

    return Padding(padding: padding, child: child);
  }
}

/// Adaptive column widget that wraps based on screen size
class AdaptiveColumn extends StatelessWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final bool scrollable;
  final EdgeInsets scrollPadding;

  const AdaptiveColumn({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.mainAxisSize = MainAxisSize.max,
    this.scrollable = false,
    this.scrollPadding = const EdgeInsets.all(0),
  });

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: mainAxisSize,
      children: children,
    );

    if (scrollable) {
      return SingleChildScrollView(
        padding: scrollPadding,
        child: column,
      );
    }

    return column;
  }
}

/// Adaptive container that constrains max width on desktop
class AdaptiveContainer extends StatelessWidget {
  final Widget child;
  final double? mobileMaxWidth;
  final double? tabletMaxWidth;
  final double desktopMaxWidth;
  final EdgeInsets padding;
  final Color? backgroundColor;
  final Border? border;
  final BorderRadius? borderRadius;

  const AdaptiveContainer({
    super.key,
    required this.child,
    this.mobileMaxWidth,
    this.tabletMaxWidth,
    this.desktopMaxWidth = 1200,
    this.padding = const EdgeInsets.all(0),
    this.backgroundColor,
    this.border,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final maxWidth = context.isDesktop
        ? desktopMaxWidth
        : context.isTablet
            ? (tabletMaxWidth ?? double.infinity)
            : (mobileMaxWidth ?? double.infinity);

    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: border,
        borderRadius: borderRadius,
      ),
      child: child,
    );
  }
}

/// Responsive divider that adapts to screen size
class AdaptiveDivider extends StatelessWidget {
  final bool showOnPhone;
  final bool showOnTablet;
  final bool showOnDesktop;
  final double height;
  final Color? color;

  const AdaptiveDivider({
    super.key,
    this.showOnPhone = true,
    this.showOnTablet = true,
    this.showOnDesktop = true,
    this.height = 1,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final shouldShow = context.isDesktop
        ? showOnDesktop
        : context.isTablet
            ? showOnTablet
            : showOnPhone;

    if (!shouldShow) {
      return const SizedBox.shrink();
    }

    return Divider(height: height, color: color);
  }
}
