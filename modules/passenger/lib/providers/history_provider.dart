import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/trip_record_model.dart';

/// Static ride history feed (2.18 Ride History). Also used to source the
/// "most recent" trip for the 2.14 Ride Completion summary screen.
final rideHistoryProvider = Provider<List<TripRecord>>((ref) {
  final now = DateTime.now();
  return [
    TripRecord(
      id: 'trip_now',
      rideOptionName: 'Economy',
      pickupTitle: 'Jl. Braga, Bandung',
      destinationTitle: 'Menara BRI, Jl. Asia Afrika',
      completedAt: now,
      distanceKm: 8.4,
      durationMinutes: 18,
      fareTotal: 63500,
      paymentMethodLabel: 'Cash',
      status: TripRecordStatus.completed,
      passengerRating: null,
    ),
    TripRecord(
      id: 'trip_1',
      rideOptionName: 'Premium',
      pickupTitle: 'Home',
      destinationTitle: 'Husein Sastranegara Airport',
      completedAt: now.subtract(const Duration(days: 1, hours: 3)),
      distanceKm: 12.1,
      durationMinutes: 27,
      fareTotal: 98000,
      paymentMethodLabel: 'Credit card',
      status: TripRecordStatus.completed,
      passengerRating: 5.0,
    ),
    TripRecord(
      id: 'trip_2',
      rideOptionName: 'Motorcycle',
      pickupTitle: 'Trans Studio Mall',
      destinationTitle: 'Work',
      completedAt: now.subtract(const Duration(days: 2, hours: 5)),
      distanceKm: 5.3,
      durationMinutes: 14,
      fareTotal: 21500,
      paymentMethodLabel: 'Wallet',
      status: TripRecordStatus.completed,
      passengerRating: 4.0,
    ),
    TripRecord(
      id: 'trip_3',
      rideOptionName: 'Economy',
      pickupTitle: 'Home',
      destinationTitle: 'Paskal Food Market',
      completedAt: now.subtract(const Duration(days: 4)),
      distanceKm: 6.7,
      durationMinutes: 16,
      fareTotal: 32000,
      paymentMethodLabel: 'Cash',
      status: TripRecordStatus.cancelled,
    ),
    TripRecord(
      id: 'trip_4',
      rideOptionName: 'XL / Family',
      pickupTitle: 'Home',
      destinationTitle: 'Bandung Zoo',
      completedAt: now.add(const Duration(days: 2, hours: 2)),
      distanceKm: 9.8,
      durationMinutes: 22,
      fareTotal: 71000,
      paymentMethodLabel: 'Corporate account',
      status: TripRecordStatus.upcoming,
    ),
  ];
});

final searchQueryHistoryProvider = StateProvider<String>((ref) => '');

final filteredHistoryProvider = Provider<List<TripRecord>>((ref) {
  final query = ref.watch(searchQueryHistoryProvider).trim().toLowerCase();
  final all = ref.watch(rideHistoryProvider);
  if (query.isEmpty) return all;
  return all
      .where((t) =>
          t.pickupTitle.toLowerCase().contains(query) ||
          t.destinationTitle.toLowerCase().contains(query) ||
          t.rideOptionName.toLowerCase().contains(query))
      .toList();
});
