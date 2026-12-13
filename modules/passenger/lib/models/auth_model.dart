/// A device that has an active or past session on this account
/// (2.1 Account & Identity — Device management).
class DeviceSession {
  final String id;
  final String deviceName;
  final String location;
  final DateTime lastActive;
  final bool isCurrent;

  const DeviceSession({
    required this.id,
    required this.deviceName,
    required this.location,
    required this.lastActive,
    this.isCurrent = false,
  });
}

enum LoginMethod { email, phone, google, apple }

extension LoginMethodX on LoginMethod {
  String get label {
    switch (this) {
      case LoginMethod.email:
        return 'Email';
      case LoginMethod.phone:
        return 'Phone';
      case LoginMethod.google:
        return 'Google';
      case LoginMethod.apple:
        return 'Apple';
    }
  }
}

/// Overall authentication state for the app (2.1 Account & Identity).
class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? pendingIdentifier; // email/phone awaiting OTP verification
  final bool mfaEnabled;
  final String? errorMessage;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.pendingIdentifier,
    this.mfaEnabled = false,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? pendingIdentifier,
    bool? mfaEnabled,
    String? errorMessage,
    bool clearError = false,
    bool clearPending = false,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      pendingIdentifier: clearPending ? null : (pendingIdentifier ?? this.pendingIdentifier),
      mfaEnabled: mfaEnabled ?? this.mfaEnabled,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
