/// The passenger's personal profile (2.2 Passenger Profile).
class PassengerProfile {
  final String fullName;
  final String initials;
  final String phone;
  final String email;
  final DateTime? dateOfBirth;
  final Gender? gender;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final List<String> accessibilityRequirements;
  final RidePreferences ridePreferences;

  const PassengerProfile({
    required this.fullName,
    required this.initials,
    required this.phone,
    required this.email,
    this.dateOfBirth,
    this.gender,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.accessibilityRequirements = const [],
    this.ridePreferences = const RidePreferences(),
  });

  PassengerProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    DateTime? dateOfBirth,
    Gender? gender,
    String? emergencyContactName,
    String? emergencyContactPhone,
    List<String>? accessibilityRequirements,
    RidePreferences? ridePreferences,
  }) {
    return PassengerProfile(
      fullName: fullName ?? this.fullName,
      initials: fullName != null ? _initialsOf(fullName) : initials,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
      accessibilityRequirements: accessibilityRequirements ?? this.accessibilityRequirements,
      ridePreferences: ridePreferences ?? this.ridePreferences,
    );
  }

  static String _initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'initials': initials,
        'phone': phone,
        'email': email,
        'dateOfBirth': dateOfBirth?.toIso8601String(),
        'gender': gender?.name,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'accessibilityRequirements': accessibilityRequirements,
        'ridePreferences': ridePreferences.toJson(),
      };

  factory PassengerProfile.fromJson(Map<String, dynamic> json) {
    return PassengerProfile(
      fullName: json['fullName'] as String,
      initials: json['initials'] as String,
      phone: json['phone'] as String,
      email: json['email'] as String,
      dateOfBirth: json['dateOfBirth'] != null ? DateTime.tryParse(json['dateOfBirth'] as String) : null,
      gender: json['gender'] != null
          ? Gender.values.firstWhere((g) => g.name == json['gender'], orElse: () => Gender.preferNotToSay)
          : null,
      emergencyContactName: json['emergencyContactName'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      accessibilityRequirements: (json['accessibilityRequirements'] as List?)?.cast<String>() ?? const [],
      ridePreferences: json['ridePreferences'] != null
          ? RidePreferences.fromJson(json['ridePreferences'] as Map<String, dynamic>)
          : const RidePreferences(),
    );
  }
}

enum Gender { male, female, nonBinary, preferNotToSay }

extension GenderX on Gender {
  String get label {
    switch (this) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
      case Gender.nonBinary:
        return 'Non-binary';
      case Gender.preferNotToSay:
        return 'Prefer not to say';
    }
  }
}

/// Ride-level preferences surfaced from the profile (quiet ride, temperature,
/// pet-friendly, conversation preference, etc).
class RidePreferences {
  final bool quietRide;
  final bool petFriendly;
  final bool extraLuggageSpace;
  final bool femaleDriverPreferred;

  const RidePreferences({
    this.quietRide = false,
    this.petFriendly = false,
    this.extraLuggageSpace = false,
    this.femaleDriverPreferred = false,
  });

  RidePreferences copyWith({
    bool? quietRide,
    bool? petFriendly,
    bool? extraLuggageSpace,
    bool? femaleDriverPreferred,
  }) {
    return RidePreferences(
      quietRide: quietRide ?? this.quietRide,
      petFriendly: petFriendly ?? this.petFriendly,
      extraLuggageSpace: extraLuggageSpace ?? this.extraLuggageSpace,
      femaleDriverPreferred: femaleDriverPreferred ?? this.femaleDriverPreferred,
    );
  }

  Map<String, dynamic> toJson() => {
        'quietRide': quietRide,
        'petFriendly': petFriendly,
        'extraLuggageSpace': extraLuggageSpace,
        'femaleDriverPreferred': femaleDriverPreferred,
      };

  factory RidePreferences.fromJson(Map<String, dynamic> json) {
    return RidePreferences(
      quietRide: json['quietRide'] as bool? ?? false,
      petFriendly: json['petFriendly'] as bool? ?? false,
      extraLuggageSpace: json['extraLuggageSpace'] as bool? ?? false,
      femaleDriverPreferred: json['femaleDriverPreferred'] as bool? ?? false,
    );
  }
}
