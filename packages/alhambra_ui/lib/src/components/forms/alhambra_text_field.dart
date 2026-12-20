import 'package:flutter/material.dart';

import 'ah_text_form_field.dart';

/// Backwards-compatible legacy text field.
///
/// Prefer [AHTextFormField] for new code.
@Deprecated('Use AHTextFormField.')
class AlhambraTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final String? initialValue;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final bool obscureText;
  final int maxLines;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool enabled;

  const AlhambraTextField({
    super.key,
    required this.label,
    this.hint,
    this.initialValue,
    this.controller,
    this.onChanged,
    this.validator,
    this.obscureText = false,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
    this.enabled = true,
  }) : assert(controller == null || initialValue == null);

  @override
  Widget build(BuildContext context) {
    return AHTextFormField(
      label: label,
      hint: hint,
      initialValue: initialValue,
      controller: controller,
      onChanged: onChanged,
      validator: validator,
      obscureText: obscureText,
      maxLines: maxLines,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      enabled: enabled,
    );
  }
}
