import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../../theme/app_theme.dart';

/// Primary action button used for main actions (Submit, Continue, Save, etc.)
///
/// This is the main call-to-action button in the app.
/// Use [PrimaryButton] when you want the user to perform the primary action on a screen.
///
/// Example:
/// ```dart
/// PrimaryButton(
///   onPressed: () => handleSubmit(),
///   label: 'Submit Request',
/// )
///
/// // With icon
/// PrimaryButton.icon(
///   onPressed: () => handleSubmit(),
///   label: 'Send Message',
///   icon: Icons.send_rounded,
/// )
///
/// // Loading state
/// PrimaryButton(
///   onPressed: isLoading ? null : () => handleSubmit(),
///   label: 'Uploading...',
///   isLoading: isLoading,
/// )
/// ```
class PrimaryButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const PrimaryButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = AppSize.minButtonHeight,
    this.backgroundColor,
    this.foregroundColor,
  });

  /// Constructor with icon support
  factory PrimaryButton.icon({
    required VoidCallback? onPressed,
    required String label,
    required IconData icon,
    bool isLoading = false,
    double? width,
    double height = AppSize.minButtonHeight,
    Color? backgroundColor,
    Color? foregroundColor,
  }) =>
      PrimaryButton(
        onPressed: onPressed,
        label: label,
        icon: icon,
        isLoading: isLoading,
        width: width,
        height: height,
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
      );

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  late bool _isPressed;

  @override
  void initState() {
    super.initState();
    _isPressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null && !widget.isLoading;
    final bgColor = widget.backgroundColor ?? AppColors.accent;
    final fgColor = widget.foregroundColor ?? Colors.white;

    final button = Material(
      color: isEnabled ? bgColor : bgColor.withOpacity(0.5),
      borderRadius: AppBorderRadius.md,
      child: InkWell(
        onTap: isEnabled ? widget.onPressed : null,
        borderRadius: AppBorderRadius.md,
        child: Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: AppBorderRadius.md,
            boxShadow: isEnabled ? AppShadow.buttonShadow : [],
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: AppDuration.fast,
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: widget.isLoading
                  ? SizedBox(
                      height: AppIconSize.sm,
                      width: AppIconSize.sm,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        valueColor: AlwaysStoppedAnimation<Color>(fgColor),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(
                            widget.icon,
                            color: fgColor,
                            size: AppIconSize.sm,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                        Text(
                          widget.label,
                          style: AppTypography.button.copyWith(color: fgColor),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );

    if (widget.width != null) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
