import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/observability_provider.dart';
import '../widgets/auth/auth_widgets.dart';
import '../widgets/common/app_primary_button.dart';

/// 2.1 Account & Identity — OTP verification
/// Used both for verifying a new login/registration and, when MFA is
/// enabled, as the second factor during sign-in.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  String _code = '';

  @override
  Widget build(BuildContext context) {
    final l10n = PassengerLocalizations.of(context)!;
    final auth = ref.watch(authProvider);
    final notifier = ref.read(authProvider.notifier);
    final identifier = auth.pendingIdentifier ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Verify it\'s you')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.sms_rounded, color: AppColors.primary, size: 30),
              ),
              const SizedBox(height: 18),
              Text(l10n.otpTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                identifier.isEmpty ? 'We sent a 4-digit code to your device' : 'We sent a 4-digit code to $identifier',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),
              OtpInputRow(onChanged: (value) => setState(() => _code = value)),
              if (auth.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(auth.errorMessage!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
              ],
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: l10n.otpVerify,
                icon: Icons.check_rounded,
                isLoading: auth.isLoading,
                onPressed: _code.length == 4
                    ? () async {
                        final ok = await notifier.verifyOtp(_code);
                        if (ok && context.mounted) {
                          ref.read(analyticsServiceProvider).logLogin('otp');
                          // Clear any imperatively-pushed screens (this OTP
                          // screen was pushed on top of the '/login' GoRoute
                          // page via Navigator.push from LoginScreen/RegisterScreen).
                          // We don't navigate explicitly beyond that — flipping
                          // `isAuthenticated` above already notifies GoRouter's
                          // `refreshListenable`, which re-runs `redirect` and
                          // sends the passenger to '/' (or a pending deep link
                          // captured in `?from=`) on its own.
                          Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
                        }
                      }
                    : null,
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: () {},
                child: Text(l10n.otpResend, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
