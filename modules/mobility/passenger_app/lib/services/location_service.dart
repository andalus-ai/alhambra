import 'package:geolocator/geolocator.dart';

/// Thin wrapper around `geolocator` so the rest of the app depends on this
/// interface rather than the plugin directly (2.4 Maps & Location — real
/// device GPS, replacing the hardcoded Bandung coordinates used elsewhere
/// in the demo data).
///
/// This talks to real platform location services. On a real device/emulator
/// with location permissions granted, [getCurrentPosition] returns the
/// actual GPS fix. It fails gracefully (throws [LocationServiceException])
/// if services are disabled or permission is denied, so callers can fall
/// back to the demo coordinates already used throughout the app.
class LocationService {
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  Future<LocationPermission> requestPermission() => Geolocator.requestPermission();

  /// Ensures location services are on and permission is granted, requesting
  /// permission if needed. Throws [LocationServiceException] with a
  /// human-readable reason if it can't proceed.
  Future<void> ensureReady() async {
    if (!await isServiceEnabled()) {
      throw const LocationServiceException('Location services are turned off on this device.');
    }
    var permission = await checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationServiceException('Location permission was denied.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException('Location permission is permanently denied. Enable it in system settings.');
    }
  }

  /// Returns the current GPS fix. Callers should catch
  /// [LocationServiceException] and fall back to a default location.
  Future<Position> getCurrentPosition() async {
    await ensureReady();
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  /// A live stream of position updates for "Live GPS" tracking mode
  /// (2.4 Maps & Location). Only starts emitting once permission is granted.
  Stream<Position> watchPosition({int distanceFilterMeters = 10}) async* {
    await ensureReady();
    yield* Geolocator.getPositionStream(
      locationSettings: LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilterMeters),
    );
  }
}

class LocationServiceException implements Exception {
  final String message;
  const LocationServiceException(this.message);

  @override
  String toString() => message;
}
