import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/auth_model.dart';
import '../repositories/auth_repository.dart';

/// The repository is exposed as its own provider so it can be overridden —
/// in tests, or later with a real backend implementation — without
/// touching [AuthNotifier] at all.
final authRepositoryProvider = Provider<AuthRepository>((ref) => InMemoryAuthRepository());

/// Manages sign-up / login / OTP / MFA / session state. All calls delegate
/// to [AuthRepository]; this notifier only owns UI-facing state (loading
/// flags, error messages, the in-progress OTP identifier) and orchestrates
/// calls to the repository.
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState(isLoading: true)) {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final wasActive = await _repository.hasActiveSession();
    state = state.copyWith(isAuthenticated: wasActive, isLoading: false);
  }

  Future<void> loginWithIdentifier(String identifier) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _repository.requestOtp(identifier);
    state = state.copyWith(isLoading: false, pendingIdentifier: identifier);
  }

  Future<void> loginWithSocial(LoginMethod method) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _repository.loginWithSocial(method);
    state = state.copyWith(isLoading: false, isAuthenticated: true);
    await _repository.persistSession(true);
  }

  /// Signs in via a successful biometric prompt (2.1 — fast unlock). The
  /// actual Face ID/fingerprint check happens in the caller (see
  /// `login_screen.dart`) via [BiometricService]; this method just records
  /// the resulting session the same way any other successful login would.
  Future<void> loginWithBiometrics() async {
    state = state.copyWith(isLoading: true, clearError: true);
    state = state.copyWith(isLoading: false, isAuthenticated: true);
    await _repository.persistSession(true);
  }

  Future<bool> verifyOtp(String code) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final identifier = state.pendingIdentifier ?? '';
    final ok = await _repository.verifyOtp(identifier, code);
    if (!ok) {
      state = state.copyWith(isLoading: false, errorMessage: 'Enter the 4-digit code sent to you');
      return false;
    }
    state = state.copyWith(isLoading: false, isAuthenticated: true, clearPending: true);
    await _repository.persistSession(true);
    return true;
  }

  void toggleMfa(bool value) => state = state.copyWith(mfaEnabled: value);

  Future<void> changePassword(String current, String next) async {
    state = state.copyWith(isLoading: true);
    await _repository.changePassword(current, next);
    state = state.copyWith(isLoading: false);
  }

  Future<void> logout() async {
    state = const AuthState();
    await _repository.persistSession(false);
  }

  Future<void> deleteAccount() async {
    state = state.copyWith(isLoading: true);
    await _repository.deleteAccount();
    state = const AuthState();
    await _repository.persistSession(false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

/// Registered devices with active/past sessions (2.1 Device management),
/// sourced from the repository rather than hardcoded here.
final deviceSessionsProvider = FutureProvider<List<DeviceSession>>((ref) {
  return ref.watch(authRepositoryProvider).fetchDeviceSessions();
});
