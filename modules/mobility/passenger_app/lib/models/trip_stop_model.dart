import 'place_model.dart';

/// A single stop within a trip plan (pickup, waypoint, or final destination).
class TripStop {
  final String id;
  final PlaceModel? place;
  final TripStopType type;

  const TripStop({required this.id, required this.type, this.place});

  TripStop copyWith({PlaceModel? place}) {
    return TripStop(id: id, type: type, place: place ?? this.place);
  }
}

enum TripStopType { pickup, waypoint, destination }

/// Aggregate destination plan: pickup + N waypoints + destination,
/// plus route-level options (schedule, tolls, etc).
class DestinationPlan {
  final List<TripStop> stops;
  final bool isScheduled;
  final DateTime? scheduledAt;
  final bool avoidTolls;
  final bool avoidHighways;
  final RouteOption selectedRoute;

  const DestinationPlan({
    required this.stops,
    this.isScheduled = false,
    this.scheduledAt,
    this.avoidTolls = false,
    this.avoidHighways = false,
    this.selectedRoute = RouteOption.fastest,
  });

  DestinationPlan copyWith({
    List<TripStop>? stops,
    bool? isScheduled,
    DateTime? scheduledAt,
    bool? avoidTolls,
    bool? avoidHighways,
    RouteOption? selectedRoute,
  }) {
    return DestinationPlan(
      stops: stops ?? this.stops,
      isScheduled: isScheduled ?? this.isScheduled,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      avoidTolls: avoidTolls ?? this.avoidTolls,
      avoidHighways: avoidHighways ?? this.avoidHighways,
      selectedRoute: selectedRoute ?? this.selectedRoute,
    );
  }

  factory DestinationPlan.empty() => const DestinationPlan(stops: []);
}

enum RouteOption { fastest, shortest, ecoFriendly }

extension RouteOptionX on RouteOption {
  String get label {
    switch (this) {
      case RouteOption.fastest:
        return 'Fastest';
      case RouteOption.shortest:
        return 'Shortest';
      case RouteOption.ecoFriendly:
        return 'Eco-friendly';
    }
  }

  int get etaMinutes {
    switch (this) {
      case RouteOption.fastest:
        return 18;
      case RouteOption.shortest:
        return 22;
      case RouteOption.ecoFriendly:
        return 25;
    }
  }

  double get distanceKm {
    switch (this) {
      case RouteOption.fastest:
        return 8.4;
      case RouteOption.shortest:
        return 7.1;
      case RouteOption.ecoFriendly:
        return 7.9;
    }
  }
}
