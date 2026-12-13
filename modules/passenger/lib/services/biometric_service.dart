import 'package:local_auth/local_auth.dart';

/// Wraps `local_auth` for real Face ID / fingerprint / device-credential
/// authentication (2.1 Account & Identity — MFA / fast unlock). This talks
/// to real platform biometric APIs; on a device/emulator with biometrics
/// enrolled, [authenticate] genuinely prompts Face ID or a fingerprint
/// dialog and returns whether it succeeded.
class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isSupported() => _auth.isDeviceSupported();

  Future<bool> hasEnrolledBiometrics() async {
    if (!await _auth.canCheckBiometrics) return false;
    final available = await _auth.getAvailableBiometrics();
    return available.isNotEmpty;
  }

  /// Prompts the OS biometric dialog. Returns false (not an exception) for
  /// any failure — cancellation, no biometrics enrolled, lockout, etc. —
  /// since callers should treat all of those as "fall back to PIN/password"
  /// rather than crash.
  Future<bool> authenticate({String reason = 'Confirm it\'s you to continue'}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }
}
