import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../../theme/app_theme.dart';
import '../buttons/primary_button.dart';
import '../buttons/secondary_button.dart';

/// Error state widget for displaying errors with retry capability
///
/// Use this when an operation fails and the user should retry.
/// Shows error details with action buttons.
///
/// Example:
/// ```dart
/// if (state.hasError) {
///   return ErrorState(
///     title: 'Failed to Load',
///     message: state.errorMessage,
///     onRetry: () => state.retry(),
///   );
/// }
/// ```
class ErrorState extends StatelessWidget {
  final String title;
  final String message;
  final String retryLabel;
  final String? closeLabel;
  final VoidCallback onRetry;
  final VoidCallback? onClose;
  final IconData icon;
  final Color? iconColor;

  const ErrorState({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
    this.retryLabel = 'Try Again',
    this.closeLabel,
    this.onClose,
    this.icon = Icons.error_outline_rounded,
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
            // Error Icon
            Container(
              width: 80.0,
              height: 80.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (iconColor ?? AppColors.red).withOpacity(0.1),
              ),
              child: Icon(
                icon,
                size: 40.0,
                color: iconColor ?? AppColors.red,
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

            const SizedBox(height: AppSpacing.lg),

            // Action buttons
            if (closeLabel != null && onClose != null)
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      onPressed: onClose,
                      label: closeLabel!,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PrimaryButton(
                      onPressed: onRetry,
                      label: retryLabel,
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  onPressed: onRetry,
                  label: retryLabel,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Inline error message widget for form validation errors
///
/// Shows a small error message below form fields or inline in content.
///
/// Example:
/// ```dart
/// Column(
///   children: [
///     TextField(...),
///     if (hasError)
///       InlineError(message: 'Invalid email format'),
///   ],
/// )
/// ```
class InlineError extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color? color;

  const InlineError({
    super.key,
    required this.message,
    this.icon = Icons.error_rounded,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final errorColor = color ?? AppColors.red;

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.sm,
        left: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: AppIconSize.xs,
            color: errorColor,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.error.copyWith(color: errorColor),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen network error state
///
/// Use when there's no internet connection or network error.
class NetworkErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final String? message;

  const NetworkErrorState({
    super.key,
    required this.onRetry,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return ErrorState(
      icon: Icons.wifi_off_rounded,
      iconColor: AppColors.text3,
      title: 'No Internet',
      message: message ?? 'Check your connection and try again',
      onRetry: onRetry,
      retryLabel: 'Retry',
    );
  }
}

/// Unauthorized/authentication error state
class UnauthorizedErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const UnauthorizedErrorState({
    super.key,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ErrorState(
      icon: Icons.lock_outline_rounded,
      iconColor: AppColors.text3,
      title: 'Session Expired',
      message: 'Your session has expired. Please log in again.',
      onRetry: onRetry,
      retryLabel: 'Log In',
    );
  }
}

/// Server error state
class ServerErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final String? code;

  const ServerErrorState({
    super.key,
    required this.onRetry,
    this.code,
  });

  @override
  Widget build(BuildContext context) {
    return ErrorState(
      icon: Icons.cloud_off_rounded,
      title: 'Server Error',
      message: 'Something went wrong. ${code != null ? 'Error: $code' : 'Please try again.'}',
      onRetry: onRetry,
    );
  }
}
