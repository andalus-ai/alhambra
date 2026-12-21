import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/auth_model.dart';

/// Labeled auth text field, reused across login/register/security screens.
class AuthTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData? icon;

  const AuthTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon != null ? Icon(icon, size: 19, color: AppColors.textSecondary) : null,
          ),
        ),
      ],
    );
  }
}

/// A single social/alternate login option button (Google, Apple, ...).
class SocialLoginButton extends StatelessWidget {
  final LoginMethod method;
  final VoidCallback onTap;

  const SocialLoginButton({super.key, required this.method, required this.onTap});

  IconData get _icon {
    switch (method) {
      case LoginMethod.google:
        return Icons.g_mobiledata_rounded;
      case LoginMethod.apple:
        return Icons.apple_rounded;
      case LoginMethod.email:
        return Icons.email_rounded;
      case LoginMethod.phone:
        return Icons.phone_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(_icon, size: 20),
        label: Text('Continue with ${method.label}', style: const TextStyle(fontSize: 12.5)),
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
      ),
    );
  }
}

/// Segmented 4-digit OTP input used for phone/email verification and MFA.
class OtpInputRow extends StatefulWidget {
  final ValueChanged<String> onChanged;
  const OtpInputRow({super.key, required this.onChanged});

  @override
  State<OtpInputRow> createState() => _OtpInputRowState();
}

class _OtpInputRowState extends State<OtpInputRow> {
  final List<TextEditingController> _controllers = List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(4, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _notify() => widget.onChanged(_controllers.map((c) => c.text).join());

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: SizedBox(
            width: 52,
            height: 58,
            child: TextField(
              controller: _controllers[i],
              focusNode: _nodes[i],
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              maxLength: 1,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(counterText: ''),
              onChanged: (value) {
                if (value.isNotEmpty && i < 3) _nodes[i + 1].requestFocus();
                if (value.isEmpty && i > 0) _nodes[i - 1].requestFocus();
                _notify();
              },
            ),
          ),
        );
      }),
    );
  }
}
