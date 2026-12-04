import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:partpulse/core/keyboard.dart';
import 'package:partpulse/data/models.dart';
import 'package:partpulse/theme/app_theme.dart';

/// Shows a friendly message for any error thrown by the backend.
void showError(BuildContext context, Object e) {
  final msg = e is BackendException ? e.friendly : 'Something went wrong. Please try again.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: AppColors.red));
}

void showInfo(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

/// Runs [task] behind a blocking spinner. Returns true on success.
Future<bool> runBusy(BuildContext context, Future<void> Function() task) async {
  hideKeyboard();
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Center(child: CircularProgressIndicator(color: AppColors.accent)),
  );
  try {
    await task();
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    return true;
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      showError(context, e);
    }
    return false;
  }
}

class FieldLabel extends StatelessWidget {
  final String text;
  final bool required;
  const FieldLabel(this.text, {super.key, this.required = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(TextSpan(
          text: text,
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.text2),
          children: [if (required) TextSpan(text: ' *', style: TextStyle(color: AppColors.red))],
        )),
      );
}

/// Text field with always-visible dark text (fixes the "invisible text" bug)
/// and keyboard handling: Next moves on, Done closes the keyboard.
class AppInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final TextInputAction action;
  final int maxLines;
  final bool enabled;
  final String? prefixText;
  final IconData? suffixIcon;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  const AppInput({
    super.key,
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.action = TextInputAction.next,
    this.maxLines = 1,
    this.enabled = true,
    this.prefixText,
    this.suffixIcon,
    this.onChanged,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        textInputAction: maxLines > 1 ? TextInputAction.newline : action,
        maxLines: maxLines,
        onChanged: onChanged,
        inputFormatters: inputFormatters,
        onSubmitted: (_) {
          if (action == TextInputAction.done) hideKeyboard();
        },
        onTapOutside: (_) => hideKeyboard(),
        style: TextStyle(fontSize: 15, color: enabled ? AppColors.text : AppColors.text3),
        cursorColor: AppColors.accent,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppColors.text3),
          prefixText: prefixText,
          prefixStyle: TextStyle(color: AppColors.text2, fontSize: 15),
          suffixIcon: suffixIcon == null ? null : Icon(suffixIcon, size: 18, color: AppColors.text3),
          filled: true,
          fillColor: enabled ? AppColors.surface : AppColors.surface2,
        ),
      );
}

/// Read-only value with a lock icon (email, verified phone/address...).
class LockedValue extends StatelessWidget {
  final String label;
  final String value;
  final String? hint;
  const LockedValue({super.key, required this.label, required this.value, this.hint});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FieldLabel(label),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(children: [
                Expanded(child: Text(value, style: TextStyle(fontSize: 15, color: AppColors.text2))),
                Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.text3),
              ]),
            ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(hint!, style: TextStyle(fontSize: 11.5, color: AppColors.text3)),
              ),
          ],
        ),
      );
}

/// Simple dropdown styled like the inputs.
class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final List<T> items;
  final String hint;
  final String Function(T) labelOf;
  final ValueChanged<T?>? onChanged;

  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.hint,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        onTap: hideKeyboard,
        dropdownColor: AppColors.bg,
        style: TextStyle(fontSize: 15, color: AppColors.text),
        hint: Text(hint, style: TextStyle(color: AppColors.text3)),
        items: items.map((i) => DropdownMenuItem<T>(value: i, child: Text(labelOf(i)))).toList(),
        onChanged: onChanged,
        decoration: InputDecoration(filled: true, fillColor: AppColors.surface),
      );
}

/// Orange primary button used at the bottom of forms.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.border,
            disabledForegroundColor: AppColors.text3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
            Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

/// Banner shown at the top in demo mode so testers know payments are fake.
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: AppColors.yellowBg,
        child: Text(
          'DEMO MODE — data is not saved and no real payment is taken',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.accentDim),
        ),
      );
}
