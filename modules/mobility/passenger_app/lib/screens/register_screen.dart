import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/observability_provider.dart';
import '../widgets/auth/auth_widgets.dart';
import '../widgets/common/app_primary_button.dart';
import 'otp_verification_screen.dart';

/// 2.1 Account & Identity — Registration
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final l10n = PassengerLocalizations.of(context)!;
    final auth = ref.watch(authProvider);
    final notifier = ref.read(authProvider.notifier);

    ref.listen(authProvider, (previous, next) {
      if (next.pendingIdentifier != null && previous?.pendingIdentifier != next.pendingIdentifier) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OtpVerificationScreen()));
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text(l10n.registerTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(l10n.registerSubtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 24),
            AuthTextField(label: l10n.registerFullName, hint: 'Jasmine Sari', controller: _nameController, icon: Icons.person_rounded),
            const SizedBox(height: 16),
            AuthTextField(
              label: l10n.registerEmail,
              hint: 'you@example.com',
              controller: _emailController,
              icon: Icons.email_rounded,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: l10n.registerPhone,
              hint: '+62 812-0000-0000',
              controller: _phoneController,
              icon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'By continuing you agree to our Terms of Service and Privacy Policy.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 22),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _emailController,
              builder: (context, value, _) {
                return AppPrimaryButton(
                  label: l10n.registerCreateAccount,
                  icon: Icons.arrow_forward_rounded,
                  isLoading: auth.isLoading,
                  onPressed: value.text.trim().isEmpty
                      ? null
                      : () {
                          ref.read(analyticsServiceProvider).logSignUp('email');
                          notifier.loginWithIdentifier(value.text.trim());
                        },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
