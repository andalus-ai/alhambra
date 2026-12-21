import 'dart:async';
import '../core/storage/local_store.dart';
import '../models/auth_model.dart';

/// Abstract boundary between the app and whatever actually authenticates a
/// user. [InMemoryAuthRepository] simulates a backend; a real deployment
/// swaps in e.g. `HttpAuthRepository` or a Firebase-backed one without any
/// other file in the app needing to change — [AuthNotifier] only talks to
/// this interface.
abstract class AuthRepository {
  /// Sends an OTP to the given email/phone. Returns nothing; success is
  /// implied unless an exception is thrown.
  Future<void> requestOtp(String identifier);

  /// Verifies the OTP code for the most recent [requestOtp] call.
  Future<bool> verifyOtp(String identifier, String code);

  Future<void> loginWithSocial(LoginMethod method);

  Future<void> changePassword(String currentPassword, String newPassword);

  Future<void> deleteAccount();

  /// Whether a previous session is still considered active (2.1 Session
  /// management), read from local persistence.
  Future<bool> hasActiveSession();

  Future<void> persistSession(bool isActive);

  Future<List<DeviceSession>> fetchDeviceSessions();

  Future<void> revokeDevice(String deviceId);
}

const _sessionKey = 'auth_session_active';

/// Simulated backend: short artificial delays stand in for network latency,
/// session state is the only thing actually persisted (via [LocalStore]).
class InMemoryAuthRepository implements AuthRepository {
  final List<DeviceSession> _devices = [
    DeviceSession(
      id: 'd1',
      deviceName: 'iPhone 15 Pro',
      location: 'Bandung, Indonesia',
      lastActive: DateTime.now(),
      isCurrent: true,
    ),
    DeviceSession(
      id: 'd2',
      deviceName: 'Chrome on Windows',
      location: 'Jakarta, Indonesia',
      lastActive: DateTime.now().subtract(const Duration(days: 3)),
    ),
    DeviceSession(
      id: 'd3',
      deviceName: 'iPad Air',
      location: 'Bandung, Indonesia',
      lastActive: DateTime.now().subtract(const Duration(days: 12)),
    ),
  ];

  @override
  Future<void> requestOtp(String identifier) async {
    await Future.delayed(const Duration(milliseconds: 700));
  }

  @override
  Future<bool> verifyOtp(String identifier, String code) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return code.length == 4;
  }

  @override
  Future<void> loginWithSocial(LoginMethod method) async {
    await Future.delayed(const Duration(milliseconds: 700));
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<void> deleteAccount() async {
    await Future.delayed(const Duration(milliseconds: 600));
  }

  @override
  Future<bool> hasActiveSession() async => await LocalStore.getBool(_sessionKey) ?? false;

  @override
  Future<void> persistSession(bool isActive) => LocalStore.setBool(_sessionKey, isActive);

  @override
  Future<List<DeviceSession>> fetchDeviceSessions() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_devices);
  }

  @override
  Future<void> revokeDevice(String deviceId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _devices.removeWhere((d) => d.id == deviceId);
  }
}
