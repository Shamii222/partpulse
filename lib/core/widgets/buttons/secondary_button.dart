import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../../theme/app_theme.dart';

/// Secondary action button for less important actions (Cancel, Skip, Back, etc.)
///
/// Use [SecondaryButton] for secondary actions on a screen.
/// Typically paired with a [PrimaryButton] for confirmation dialogs or forms.
///
/// Example:
/// ```dart
/// Row(
///   children: [
///     Expanded(
///       child: SecondaryButton(
///         onPressed: () => Navigator.pop(context),
///         label: 'Cancel',
///       ),
///     ),
///     SizedBox(width: AppSpacing.md),
///     Expanded(
///       child: PrimaryButton(
///         onPressed: () => handleSubmit(),
///         label: 'Confirm',
///       ),
///     ),
///   ],
/// )
/// ```
class SecondaryButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final double? width;
  final double height;
  final Color? borderColor;
  final Color? textColor;

  const SecondaryButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.width,
    this.height = AppSize.minButtonHeight,
    this.borderColor,
    this.textColor,
  });

  /// Constructor with icon support
  factory SecondaryButton.icon({
    required VoidCallback? onPressed,
    required String label,
    required IconData icon,
    double? width,
    double height = AppSize.minButtonHeight,
    Color? borderColor,
    Color? textColor,
  }) =>
      SecondaryButton(
        onPressed: onPressed,
        label: label,
        icon: icon,
        width: width,
        height: height,
        borderColor: borderColor,
        textColor: textColor,
      );

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    final textCol = textColor ?? AppColors.text;
    final borderCol = borderColor ?? AppColors.border2;

    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? onPressed : null,
        borderRadius: AppBorderRadius.md,
        child: Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            border: Border.all(
              color: isEnabled ? borderCol : borderCol.withOpacity(0.5),
              width: 1.5,
            ),
            borderRadius: AppBorderRadius.md,
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: isEnabled ? textCol : textCol.withOpacity(0.5),
                    size: AppIconSize.sm,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Text(
                  label,
                  style: AppTypography.button.copyWith(
                    color: isEnabled ? textCol : textCol.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (width != null) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
