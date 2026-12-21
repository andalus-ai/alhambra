import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/place_model.dart';
import '../services/location_service.dart';

/// Own provider so it can be mocked in tests or swapped for a fake in
/// environments (like this sandbox) without real GPS hardware.
final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

/// Holds the passenger's detected/selected current location (2.4 Maps & Location).
/// Seeded with a demo Bandung location; [detectRealLocation] below attempts
/// to replace it with the device's actual GPS fix.
final currentLocationProvider = StateProvider<PlaceModel>((ref) {
  return const PlaceModel(
    id: 'current',
    title: 'Current location',
    subtitle: 'Jl. Braga, Bandung, West Java',
    lat: -6.9147,
    lng: 107.6098,
    label: PlaceLabel.current,
  );
});

/// Surfaces the outcome of the last "detect my location" attempt so the UI
/// can show a spinner or a friendly error (e.g. "permission denied") instead
/// of silently doing nothing.
final locationDetectionStatusProvider = StateProvider<LocationDetectionStatus>((ref) {
  return const LocationDetectionStatus.idle();
});

class LocationDetectionStatus {
  final bool isLoading;
  final String? errorMessage;
  const LocationDetectionStatus.idle() : isLoading = false, errorMessage = null;
  const LocationDetectionStatus.loading() : isLoading = true, errorMessage = null;
  const LocationDetectionStatus.error(this.errorMessage) : isLoading = false;
}

/// 2.4 Maps & Location — "Detect current location" using real device GPS.
/// On success, updates [currentLocationProvider] with the real fix. On
/// failure (permission denied, services off, or no GPS hardware as in a
/// desktop/sandbox environment), leaves the existing demo location in place
/// and surfaces the reason via [locationDetectionStatusProvider].
Future<void> detectRealLocation(Ref ref) async {
  ref.read(locationDetectionStatusProvider.notifier).state = const LocationDetectionStatus.loading();
  try {
    final position = await ref.read(locationServiceProvider).getCurrentPosition();
    ref.read(currentLocationProvider.notifier).state = PlaceModel(
      id: 'current',
      title: 'Current location',
      subtitle: '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}',
      lat: position.latitude,
      lng: position.longitude,
      label: PlaceLabel.current,
    );
    ref.read(locationDetectionStatusProvider.notifier).state = const LocationDetectionStatus.idle();
  } on LocationServiceException catch (e) {
    ref.read(locationDetectionStatusProvider.notifier).state = LocationDetectionStatus.error(e.message);
  } catch (_) {
    ref.read(locationDetectionStatusProvider.notifier).state =
        const LocationDetectionStatus.error('GPS is unavailable on this device.');
  }
}

/// Whether the map is actively tracking GPS (live tracking toggle).
final isLiveTrackingProvider = StateProvider<bool>((ref) => true);

/// Search query typed into the location search bar.
final locationSearchQueryProvider = StateProvider<String>((ref) => '');

/// Static "database" of saved + recent places. In a real app this would be
/// a repository backed by local storage / API.
final savedPlacesProvider = Provider<List<PlaceModel>>((ref) {
  return const [
    PlaceModel(
      id: 'home',
      title: 'Home',
      subtitle: 'Jl. Dago Pojok No. 12, Bandung',
      lat: -6.8915,
      lng: 107.6107,
      label: PlaceLabel.home,
    ),
    PlaceModel(
      id: 'work',
      title: 'Work',
      subtitle: 'Menara BRI, Jl. Asia Afrika, Bandung',
      lat: -6.9214,
      lng: 107.6083,
      label: PlaceLabel.work,
    ),
    PlaceModel(
      id: 'fav_1',
      title: 'Paskal Food Market',
      subtitle: 'Jl. Pasir Kaliki, Bandung',
      lat: -6.9078,
      lng: 107.5953,
      label: PlaceLabel.favorite,
    ),
    PlaceModel(
      id: 'recent_1',
      title: 'Husein Sastranegara Airport',
      subtitle: 'Jl. Pajajaran, Bandung',
      lat: -6.9006,
      lng: 107.5764,
      label: PlaceLabel.recent,
    ),
    PlaceModel(
      id: 'recent_2',
      title: 'Trans Studio Mall',
      subtitle: 'Jl. Gatot Subroto, Bandung',
      lat: -6.9251,
      lng: 107.6362,
      label: PlaceLabel.recent,
    ),
  ];
});

/// Derived provider: filters saved places by the current search query.
final filteredPlacesProvider = Provider<List<PlaceModel>>((ref) {
  final query = ref.watch(locationSearchQueryProvider).trim().toLowerCase();
  final places = ref.watch(savedPlacesProvider);
  if (query.isEmpty) return places;
  return places
      .where((p) =>
          p.title.toLowerCase().contains(query) || p.subtitle.toLowerCase().contains(query))
      .toList();
});
