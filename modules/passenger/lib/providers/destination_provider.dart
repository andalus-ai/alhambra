import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/place_model.dart';
import '../models/trip_stop_model.dart';

/// Manages the multi-stop destination plan: pickup, waypoints, destination,
/// scheduling and route preferences (2.5 Destination Planning).
///
/// Hand-written StateNotifier -- no @riverpod annotations / build_runner.
class DestinationNotifier extends StateNotifier<DestinationPlan> {
  DestinationNotifier()
      : super(DestinationPlan(stops: [
          const TripStop(id: 'pickup', type: TripStopType.pickup),
          const TripStop(id: 'destination', type: TripStopType.destination),
        ]));

  void setStopPlace(String stopId, PlaceModel place) {
    state = state.copyWith(
      stops: [
        for (final s in state.stops)
          if (s.id == stopId) s.copyWith(place: place) else s,
      ],
    );
  }

  void addWaypoint() {
    final waypointCount = state.stops.where((s) => s.type == TripStopType.waypoint).length;
    final destinationIndex = state.stops.indexWhere((s) => s.type == TripStopType.destination);
    final newStop = TripStop(id: 'waypoint_${waypointCount + 1}', type: TripStopType.waypoint);
    final newStops = [...state.stops]..insert(destinationIndex, newStop);
    state = state.copyWith(stops: newStops);
  }

  void removeStop(String stopId) {
    state = state.copyWith(stops: state.stops.where((s) => s.id != stopId).toList());
  }

  void reorderStops(int oldIndex, int newIndex) {
    final stops = [...state.stops];
    if (newIndex > oldIndex) newIndex -= 1;
    final item = stops.removeAt(oldIndex);
    stops.insert(newIndex, item);
    state = state.copyWith(stops: stops);
  }

  void toggleScheduled(bool value, {DateTime? time}) {
    state = state.copyWith(isScheduled: value, scheduledAt: time);
  }

  void toggleAvoidTolls(bool value) => state = state.copyWith(avoidTolls: value);

  void toggleAvoidHighways(bool value) => state = state.copyWith(avoidHighways: value);

  void selectRoute(RouteOption option) => state = state.copyWith(selectedRoute: option);

  bool get isReadyToSearch {
    final pickup = state.stops.firstWhere((s) => s.type == TripStopType.pickup);
    final destination = state.stops.firstWhere((s) => s.type == TripStopType.destination);
    return pickup.place != null && destination.place != null;
  }
}

final destinationPlanProvider = StateNotifierProvider<DestinationNotifier, DestinationPlan>((ref) {
  return DestinationNotifier();
});
