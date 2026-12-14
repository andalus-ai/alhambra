import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../models/auth_model.dart';
import '../providers/auth_provider.dart';
import '../providers/biometric_provider.dart';
import '../providers/observability_provider.dart';
import '../widgets/auth/auth_widgets.dart';
import '../widgets/common/app_primary_button.dart';
import 'otp_verification_screen.dart';
import 'register_screen.dart';

/// 2.1 Account & Identity — Login
/// Email/phone login plus social login and, when enabled, real biometric
/// unlock (Face ID / fingerprint via `local_auth`).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  bool _biometricInProgress = false;

  Future<void> _tryBiometricLogin() async {
    setState(() => _biometricInProgress = true);
    final success = await ref.read(biometricServiceProvider).authenticate(
          reason: 'Unlock Passenger App',
        );
    setState(() => _biometricInProgress = false);
    if (success) {
      await ref.read(authProvider.notifier).loginWithBiometrics();
      ref.read(analyticsServiceProvider).logLogin('biometric');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biometric verification failed or was cancelled')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = PassengerLocalizations.of(context)!;
    final auth = ref.watch(authProvider);
    final notifier = ref.read(authProvider.notifier);
    final biometricSupported = ref.watch(biometricSupportedProvider).value ?? false;
    final biometricEnabled = ref.watch(biometricEnabledProvider);
    final showBiometric = biometricSupported && biometricEnabled;

    ref.listen(authProvider, (previous, next) {
      if (next.pendingIdentifier != null && previous?.pendingIdentifier != next.pendingIdentifier) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OtpVerificationScreen()));
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: AppColors.heroGradient),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.directions_car_filled_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 24),
              Text(l10n.loginWelcome, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(l10n.loginSubtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5)),
              const SizedBox(height: 28),
              AuthTextField(
                label: l10n.loginIdentifierHint,
                hint: 'you@example.com',
                controller: _identifierController,
                icon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              if (auth.errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(auth.errorMessage!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
              ],
              const SizedBox(height: 20),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _identifierController,
                builder: (context, value, _) {
                  return AppPrimaryButton(
                    label: l10n.commonContinue,
                    icon: Icons.arrow_forward_rounded,
                    isLoading: auth.isLoading,
                    onPressed: value.text.trim().isEmpty
                        ? null
                        : () => notifier.loginWithIdentifier(value.text.trim()),
                  );
                },
              ),
              const SizedBox(height: 20),
              if (showBiometric) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _biometricInProgress ? null : _tryBiometricLogin,
                    icon: _biometricInProgress
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.fingerprint_rounded, size: 20),
                    label: const Text('Unlock with Face ID / Fingerprint'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(l10n.loginOrContinueWith, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  SocialLoginButton(
                    method: LoginMethod.google,
                    onTap: () {
                      notifier.loginWithSocial(LoginMethod.google);
                      ref.read(analyticsServiceProvider).logLogin('google');
                    },
                  ),
                  const SizedBox(width: 12),
                  SocialLoginButton(
                    method: LoginMethod.apple,
                    onTap: () {
                      notifier.loginWithSocial(LoginMethod.apple);
                      ref.read(analyticsServiceProvider).logLogin('apple');
                    },
                  ),
                ],
              ),
              const Spacer(),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      children: [
                        TextSpan(text: l10n.loginNoAccount),
                        TextSpan(text: l10n.loginSignUp, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
