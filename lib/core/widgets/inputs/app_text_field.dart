import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_constants.dart';
import '../../../theme/app_theme.dart';

/// Typedef for validation function
typedef FieldValidator = String? Function(String?);

/// Custom TextField with validation, error handling, and consistent styling
///
/// Replaces all hardcoded TextFields across the app with a consistent component.
/// Supports validation, input formatting, and custom decorations.
///
/// Example:
/// ```dart
/// AppTextField(
///   label: 'Email',
///   hint: 'user@example.com',
///   keyboardType: TextInputType.emailAddress,
///   validator: (value) {
///     if (value?.isEmpty ?? true) return 'Email is required';
///     if (!value!.contains('@')) return 'Invalid email format';
///     return null;
///   },
///   onChanged: (value) => setState(() {}),
/// )
///
/// // Password field with visibility toggle
/// AppTextField.password(
///   label: 'Password',
///   hint: 'Enter your password',
///   validator: (value) {
///     if ((value?.length ?? 0) < 8) return 'Password must be at least 8 characters';
///     return null;
///   },
/// )
/// ```
class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? initialValue;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final int maxLines;
  final int minLines;
  final int? maxLength;
  final bool obscureText;
  final bool enabled;
  final FieldValidator? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixIconPressed;
  final List<TextInputFormatter>? inputFormatters;
  final String? helperText;
  final Color? fillColor;
  final bool showCounter;
  final TextCapitalization textCapitalization;
  final FocusNode? focusNode;

  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.initialValue,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.done,
    this.maxLines = 1,
    this.minLines = 1,
    this.maxLength,
    this.obscureText = false,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixIconPressed,
    this.inputFormatters,
    this.helperText,
    this.fillColor,
    this.showCounter = false,
    this.textCapitalization = TextCapitalization.none,
    this.focusNode,
  });

  /// Constructor for password fields with built-in visibility toggle
  factory AppTextField.password({
    TextEditingController? controller,
    String? label = 'Password',
    String? hint = 'Enter your password',
    FieldValidator? validator,
    ValueChanged<String>? onChanged,
    VoidCallback? onEditingComplete,
    bool enabled = true,
    String? helperText,
    FocusNode? focusNode,
  }) =>
      _PasswordTextField(
        controller: controller,
        label: label,
        hint: hint,
        validator: validator,
        onChanged: onChanged,
        onEditingComplete: onEditingComplete,
        enabled: enabled,
        helperText: helperText,
        focusNode: focusNode,
      );

  /// Constructor for email fields
  factory AppTextField.email({
    TextEditingController? controller,
    String? label = 'Email',
    String? hint = 'user@example.com',
    FieldValidator? validator,
    ValueChanged<String>? onChanged,
    bool enabled = true,
    String? helperText,
    FocusNode? focusNode,
  }) =>
      AppTextField(
        controller: controller,
        label: label,
        hint: hint,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        validator: validator,
        onChanged: onChanged,
        enabled: enabled,
        helperText: helperText,
        focusNode: focusNode,
        prefixIcon: Icons.email_outlined,
      );

  /// Constructor for phone fields
  factory AppTextField.phone({
    TextEditingController? controller,
    String? label = 'Phone',
    String? hint = '+1 (555) 123-4567',
    FieldValidator? validator,
    ValueChanged<String>? onChanged,
    bool enabled = true,
    String? helperText,
    FocusNode? focusNode,
  }) =>
      AppTextField(
        controller: controller,
        label: label,
        hint: hint,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        validator: validator,
        onChanged: onChanged,
        enabled: enabled,
        helperText: helperText,
        focusNode: focusNode,
        prefixIcon: Icons.phone_outlined,
      );

  /// Constructor for number fields
  factory AppTextField.number({
    TextEditingController? controller,
    String? label,
    String? hint,
    FieldValidator? validator,
    ValueChanged<String>? onChanged,
    bool enabled = true,
    int? maxLength,
    bool decimalAllowed = false,
    String? helperText,
    FocusNode? focusNode,
  }) =>
      AppTextField(
        controller: controller,
        label: label,
        hint: hint,
        keyboardType:
            decimalAllowed ? TextInputType.number : TextInputType.number,
        validator: validator,
        onChanged: onChanged,
        enabled: enabled,
        maxLength: maxLength,
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            RegExp(r'^\d+\.?\d{0,2}'),
          ),
        ],
        helperText: helperText,
        focusNode: focusNode,
      );

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    if (widget.initialValue != null) {
      _controller.text = widget.initialValue!;
    }
    _controller.addListener(_validateInput);
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _validateInput() {
    if (widget.validator != null) {
      final error = widget.validator!(_controller.text);
      setState(() => _errorText = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: AppTypography.button.copyWith(
              color: AppColors.text2,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],

        // TextField
        TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          obscureText: widget.obscureText,
          enabled: widget.enabled,
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          minLines: widget.minLines,
          maxLength: widget.maxLength,
          textCapitalization: widget.textCapitalization,
          inputFormatters: widget.inputFormatters,
          onChanged: (value) {
            widget.onChanged?.call(value);
            _validateInput();
          },
          onEditingComplete: widget.onEditingComplete,
          onSubmitted: widget.onSubmitted,
          style: AppTypography.body,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: AppTypography.body.copyWith(color: AppColors.text3),
            filled: true,
            fillColor: widget.fillColor ?? AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            border: OutlineInputBorder(
              borderRadius: AppBorderRadius.md,
              borderSide: BorderSide(
                color: _errorText != null ? AppColors.red : AppColors.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.md,
              borderSide: BorderSide(
                color: _errorText != null ? AppColors.red : AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.md,
              borderSide: BorderSide(
                color: _errorText != null ? AppColors.red : AppColors.accent,
                width: 1.6,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.md,
              borderSide: BorderSide(color: AppColors.border),
            ),
            prefixIcon: widget.prefixIcon != null
                ? Icon(widget.prefixIcon, color: AppColors.text3)
                : null,
            suffixIcon: widget.suffixIcon != null
                ? GestureDetector(
                    onTap: widget.onSuffixIconPressed,
                    child: Icon(widget.suffixIcon, color: AppColors.text3),
                  )
                : null,
            counterText: widget.showCounter ? null : '',
            errorText: null, // We handle errors separately below
          ),
        ),

        // Helper text or Error
        if (widget.helperText != null && _errorText == null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.helperText!,
            style: AppTypography.helper,
          ),
        ],

        // Error text
        if (_errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _errorText!,
            style: AppTypography.error,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

/// Password text field with built-in visibility toggle
class _PasswordTextField extends AppTextField {
  const _PasswordTextField({
    super.controller,
    super.label,
    super.hint,
    super.validator,
    super.onChanged,
    super.onEditingComplete,
    super.enabled,
    super.helperText,
    super.focusNode,
    super.key,
  }) : super(
    obscureText: true,
    keyboardType: TextInputType.visiblePassword,
    textInputAction: TextInputAction.done,
  );

  @override
  State<AppTextField> createState() => _PasswordTextFieldState();
}

class _PasswordTextFieldState extends _AppTextFieldState {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    // This is a bit of a hack, but we need to override the obscureText
    final AppTextField widget = super.widget;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: AppTypography.button.copyWith(
              color: AppColors.text2,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          obscureText: !_showPassword,
          enabled: widget.enabled,
          onChanged: (value) {
            widget.onChanged?.call(value);
            _validateInput();
          },
          onEditingComplete: widget.onEditingComplete,
          style: AppTypography.body,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: AppTypography.body.copyWith(color: AppColors.text3),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            border: OutlineInputBorder(
              borderRadius: AppBorderRadius.md,
              borderSide: BorderSide(
                color: _errorText != null ? AppColors.red : AppColors.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.md,
              borderSide: BorderSide(
                color: _errorText != null ? AppColors.red : AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.md,
              borderSide: BorderSide(
                color: _errorText != null ? AppColors.red : AppColors.accent,
                width: 1.6,
              ),
            ),
            prefixIcon: Icon(Icons.lock_outline, color: AppColors.text3),
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _showPassword = !_showPassword),
              child: Icon(
                _showPassword ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                color: AppColors.text3,
              ),
            ),
            counterText: '',
          ),
        ),
        if (widget.helperText != null && _errorText == null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(widget.helperText!, style: AppTypography.helper),
        ],
        if (_errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(_errorText!, style: AppTypography.error),
        ],
      ],
    );
  }
}
