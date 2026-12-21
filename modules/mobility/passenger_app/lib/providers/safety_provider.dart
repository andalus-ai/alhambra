import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/safety_model.dart';

/// Manages trusted contacts who can receive live-trip shares / SOS alerts
/// (2.12 Safety Features).
class TrustedContactsNotifier extends StateNotifier<List<TrustedContact>> {
  TrustedContactsNotifier()
      : super(const [
          TrustedContact(id: 'c1', name: 'Dewi Lestari', phone: '+62 812-3456-7890', initials: 'DL'),
          TrustedContact(id: 'c2', name: 'Budi Santoso', phone: '+62 813-9988-1122', initials: 'BS'),
        ]);

  void addContact(String name, String phone) {
    final initials = name.trim().isEmpty
        ? '??'
        : name.trim().split(RegExp(r'\s+')).map((p) => p[0]).take(2).join().toUpperCase();
    state = [
      ...state,
      TrustedContact(id: 'c${state.length + 1}_${DateTime.now().millisecondsSinceEpoch}', name: name, phone: phone, initials: initials),
    ];
  }

  void removeContact(String id) => state = state.where((c) => c.id != id).toList();
}

final trustedContactsProvider = StateNotifierProvider<TrustedContactsNotifier, List<TrustedContact>>((ref) {
  return TrustedContactsNotifier();
});

/// Manages live safety state during a ride: trip sharing, audio recording,
/// safety check-ins, SOS (2.12 Safety Features / 2.13 During Ride).
class SafetyNotifier extends StateNotifier<SafetyState> {
  SafetyNotifier() : super(const SafetyState());

  void toggleShareTrip(bool value) => state = state.copyWith(tripShared: value);

  void toggleAudioRecording(bool value) => state = state.copyWith(audioRecording: value);

  void triggerSafetyCheck() => state = state.copyWith(checkStatus: SafetyCheckStatus.pending);

  void confirmSafe() => state = state.copyWith(checkStatus: SafetyCheckStatus.confirmedSafe);

  void escalate() => state = state.copyWith(checkStatus: SafetyCheckStatus.escalated);

  void resetCheck() => state = state.copyWith(checkStatus: SafetyCheckStatus.none);
}

final safetyProvider = StateNotifierProvider<SafetyNotifier, SafetyState>((ref) {
  return SafetyNotifier();
});

/// During-ride quick actions the passenger can take mid-trip
/// (2.13 During Ride): change destination, add stop, split fare, send ETA,
/// report issue, contact support, view live fare.
enum DuringRideAction { changeDestination, addStop, splitFare, sendEta, reportIssue, contactSupport, liveFare }

extension DuringRideActionX on DuringRideAction {
  String get label {
    switch (this) {
      case DuringRideAction.changeDestination:
        return 'Change destination';
      case DuringRideAction.addStop:
        return 'Add a stop';
      case DuringRideAction.splitFare:
        return 'Split fare';
      case DuringRideAction.sendEta:
        return 'Send my ETA';
      case DuringRideAction.reportIssue:
        return 'Report an issue';
      case DuringRideAction.contactSupport:
        return 'Contact support';
      case DuringRideAction.liveFare:
        return 'View live fare';
    }
  }
}
