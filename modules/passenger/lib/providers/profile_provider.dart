import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage/local_store.dart';
import '../models/profile_model.dart';

const _profileKey = 'passenger_profile';

/// Manages the passenger's profile (2.2), persisted locally via
/// [LocalStore] so edits survive an app restart — previously this reset to
/// the hardcoded seed data every time.
class ProfileNotifier extends StateNotifier<PassengerProfile> {
  ProfileNotifier()
      : super(
          const PassengerProfile(
            fullName: 'Jasmine Sari',
            initials: 'JS',
            phone: '+62 812-1122-3344',
            email: 'jasmine.sari@email.com',
            emergencyContactName: 'Dewi Lestari',
            emergencyContactPhone: '+62 812-3456-7890',
            accessibilityRequirements: [],
            ridePreferences: RidePreferences(),
          ),
        ) {
    _restore();
  }

  Future<void> _restore() async {
    final saved = await LocalStore.getJson(_profileKey);
    if (saved != null) {
      try {
        state = PassengerProfile.fromJson(saved);
      } catch (_) {
        // Corrupt/old-shape data — keep the seed default rather than crash.
      }
    }
  }

  void _persist() => LocalStore.setJson(_profileKey, state.toJson());

  void updateBasicInfo({String? fullName, String? phone, String? email}) {
    state = state.copyWith(fullName: fullName, phone: phone, email: email);
    _persist();
  }

  void setDateOfBirth(DateTime dob) {
    state = state.copyWith(dateOfBirth: dob);
    _persist();
  }

  void setGender(Gender gender) {
    state = state.copyWith(gender: gender);
    _persist();
  }

  void setEmergencyContact(String name, String phone) {
    state = state.copyWith(emergencyContactName: name, emergencyContactPhone: phone);
    _persist();
  }

  void toggleAccessibilityRequirement(String requirement) {
    final list = [...state.accessibilityRequirements];
    list.contains(requirement) ? list.remove(requirement) : list.add(requirement);
    state = state.copyWith(accessibilityRequirements: list);
    _persist();
  }

  void updateRidePreferences(RidePreferences prefs) {
    state = state.copyWith(ridePreferences: prefs);
    _persist();
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, PassengerProfile>((ref) {
  return ProfileNotifier();
});

const List<String> accessibilityOptions = [
  'Wheelchair accessible vehicle',
  'Visual assistance',
  'Hearing assistance',
  'Service animal accommodation',
  'Extra time for boarding',
];
