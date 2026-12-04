import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../../theme/app_theme.dart';

/// Full-screen loading indicator
///
/// Use this when the entire screen is loading content.
///
/// Example:
/// ```dart
/// if (state.isLoading) {
///   return LoadingWidget(message: 'Loading your requests...');
/// }
/// ```
class LoadingWidget extends StatelessWidget {
  final String? message;
  final Color? color;

  const LoadingWidget({
    super.key,
    this.message,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              color ?? AppColors.accent,
            ),
            strokeWidth: 3.0,
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              message!,
              style: TextStyle(
                fontSize: 14.0,
                color: AppColors.text3,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// Shimmer/skeleton loader for content placeholders
///
/// Use this to show a skeleton loading state that mimics the actual content shape.
/// Gives better UX than a spinning loader for content-heavy screens.
///
/// Example:
/// ```dart
/// if (state.isLoading) {
///   return SkeletonLoader(
///     count: 5,
///     height: 120.0,
///   );
/// }
/// ```
class SkeletonLoader extends StatefulWidget {
  final int count;
  final double height;
  final double? width;
  final EdgeInsetsGeometry padding;
  final bool isCircle;

  const SkeletonLoader({
    super.key,
    this.count = 1,
    this.height = 100.0,
    this.width,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.isCircle = false,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDuration.slow,
      vsync: this,
    )..repeat(reverse: true);

    _opacity = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: widget.padding,
      itemCount: widget.count,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, __) => AnimatedBuilder(
        animation: _opacity,
        builder: (context, child) {
          return Opacity(
            opacity: _opacity.value,
            child: Container(
              height: widget.height,
              width: widget.width,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: widget.isCircle
                    ? null
                    : BorderRadius.circular(AppRadius.md),
                shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Circular progress indicator overlay
///
/// Use for operations within a dialog or partial screen.
class CircularLoader extends StatelessWidget {
  final double size;
  final Color? color;
  final double strokeWidth;

  const CircularLoader({
    super.key,
    this.size = 40.0,
    this.color,
    this.strokeWidth = 3.0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? AppColors.accent,
        ),
        strokeWidth: strokeWidth,
      ),
    );
  }
}
