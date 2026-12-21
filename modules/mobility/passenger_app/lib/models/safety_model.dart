/// A trusted contact who can receive live-trip shares / SOS alerts (2.12 Safety).
class TrustedContact {
  final String id;
  final String name;
  final String phone;
  final String initials;

  const TrustedContact({required this.id, required this.name, required this.phone, required this.initials});
}

enum SafetyCheckStatus { none, pending, confirmedSafe, escalated }

/// Aggregate safety state surfaced by the Safety Center + in-ride safety sheet.
class SafetyState {
  final bool tripShared;
  final bool audioRecording;
  final SafetyCheckStatus checkStatus;
  final bool driverVerified;
  final String? verificationPin;

  const SafetyState({
    this.tripShared = false,
    this.audioRecording = false,
    this.checkStatus = SafetyCheckStatus.none,
    this.driverVerified = true,
    this.verificationPin = '4821',
  });

  SafetyState copyWith({
    bool? tripShared,
    bool? audioRecording,
    SafetyCheckStatus? checkStatus,
    bool? driverVerified,
  }) {
    return SafetyState(
      tripShared: tripShared ?? this.tripShared,
      audioRecording: audioRecording ?? this.audioRecording,
      checkStatus: checkStatus ?? this.checkStatus,
      driverVerified: driverVerified ?? this.driverVerified,
      verificationPin: verificationPin,
    );
  }
}
