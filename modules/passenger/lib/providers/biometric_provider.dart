import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage/secure_store.dart';
import '../services/biometric_service.dart';

final biometricServiceProvider = Provider<BiometricService>((ref) => BiometricService());

/// Whether this device can actually do biometric auth at all (checked once
/// per app session — device capability doesn't change while running).
final biometricSupportedProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(biometricServiceProvider);
  if (!await service.isSupported()) return false;
  return service.hasEnrolledBiometrics();
});

/// Whether the passenger has opted in to biometric login, persisted in
/// [SecureStore] (not `shared_preferences` — this flag gates a real auth
/// bypass, so it belongs in encrypted storage same as the tokens it stands
/// in for).
class BiometricEnabledNotifier extends StateNotifier<bool> {
  BiometricEnabledNotifier() : super(false) {
    _restore();
  }

  Future<void> _restore() async {
    final enabled = await SecureStore.isBiometricLoginEnabled();
    if (mounted) state = enabled;
  }

  Future<void> setEnabled(bool value) async {
    await SecureStore.setBiometricLoginEnabled(value);
    state = value;
  }
}

final biometricEnabledProvider = StateNotifierProvider<BiometricEnabledNotifier, bool>((ref) {
  return BiometricEnabledNotifier();
});
