import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../../theme/app_theme.dart';
import '../buttons/primary_button.dart';

/// Empty state widget for when there is no data to display
///
/// Shows a friendly message with optional icon and action button.
/// Use this instead of showing a blank screen.
///
/// Example:
/// ```dart
/// if (requests.isEmpty) {
///   return EmptyState(
///     icon: Icons.inbox_rounded,
///     title: 'No Requests Yet',
///     message: 'Create your first request to get started',
///     actionLabel: 'Create Request',
///     onAction: () => showCreateRequestScreen(),
///   );
/// }
/// ```
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 80.0,
              height: 80.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (iconColor ?? AppColors.accent).withOpacity(0.1),
              ),
              child: Icon(
                icon,
                size: 40.0,
                color: iconColor ?? AppColors.accent,
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Title
            Text(
              title,
              style: AppTypography.headingLg,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: AppSpacing.sm),

            // Message
            Text(
              message,
              style: AppTypography.body.copyWith(
                color: AppColors.text3,
              ),
              textAlign: TextAlign.center,
            ),

            // Action button (optional)
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: 200.0,
                child: PrimaryButton(
                  onPressed: onAction,
                  label: actionLabel!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty state for search results with no matches
class EmptySearchResult extends StatelessWidget {
  final String query;
  final VoidCallback? onClear;

  const EmptySearchResult({
    super.key,
    required this.query,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80.0,
              height: 80.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withOpacity(0.1),
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 40.0,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'No results found',
              style: AppTypography.headingLg,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No matches for "$query"',
              style: AppTypography.body.copyWith(
                color: AppColors.text3,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Try different keywords or filters',
              style: AppTypography.caption.copyWith(
                color: AppColors.text3,
              ),
              textAlign: TextAlign.center,
            ),
            if (onClear != null) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: 150.0,
                height: 40.0,
                child: PrimaryButton(
                  onPressed: onClear,
                  label: 'Clear Search',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
