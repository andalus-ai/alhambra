import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ride_option_model.dart';

/// Static catalog of ride tiers (2.6 Ride Discovery). In production this
/// would come from a Pricing/Dispatch microservice.
final rideOptionsCatalogProvider = Provider<List<RideOptionModel>>((ref) {
  return const [
    RideOptionModel(
      id: 'economy',
      name: 'Economy',
      description: 'Affordable everyday rides',
      icon: Icons.directions_car_filled_rounded,
      capacity: 4,
      etaMinutes: 3,
      baseFare: 28000,
    ),
    RideOptionModel(
      id: 'premium',
      name: 'Premium',
      description: 'Newer cars, top-rated drivers',
      icon: Icons.local_taxi_rounded,
      capacity: 4,
      etaMinutes: 5,
      baseFare: 45000,
    ),
    RideOptionModel(
      id: 'xl',
      name: 'XL / Family',
      description: 'Extra room for groups',
      icon: Icons.airport_shuttle_rounded,
      capacity: 6,
      etaMinutes: 6,
      baseFare: 58000,
    ),
    RideOptionModel(
      id: 'moto',
      name: 'Motorcycle',
      description: 'Quick trips, beat the traffic',
      icon: Icons.two_wheeler_rounded,
      capacity: 1,
      etaMinutes: 2,
      baseFare: 15000,
    ),
    RideOptionModel(
      id: 'ev',
      name: 'Electric',
      description: 'Zero-emission ride',
      icon: Icons.electric_car_rounded,
      capacity: 4,
      etaMinutes: 7,
      baseFare: 40000,
      isEcoFriendly: true,
    ),
    RideOptionModel(
      id: 'access',
      name: 'Accessible',
      description: 'Wheelchair-accessible vehicle',
      icon: Icons.accessible_forward_rounded,
      capacity: 4,
      etaMinutes: 9,
      baseFare: 32000,
      isAccessible: true,
    ),
  ];
});

/// Currently surge multiplier (would come from Pricing service based on demand).
final surgeMultiplierProvider = StateProvider<double>((ref) => 1.15);

/// Ride options enriched with the live surge multiplier.
final liveRideOptionsProvider = Provider<List<RideOptionModel>>((ref) {
  final surge = ref.watch(surgeMultiplierProvider);
  final catalog = ref.watch(rideOptionsCatalogProvider);
  return catalog
      .map((o) => RideOptionModel(
            id: o.id,
            name: o.name,
            description: o.description,
            icon: o.icon,
            capacity: o.capacity,
            etaMinutes: o.etaMinutes,
            baseFare: o.baseFare,
            surgeMultiplier: surge,
            isAccessible: o.isAccessible,
            isEcoFriendly: o.isEcoFriendly,
          ))
      .toList();
});

/// The passenger's currently selected ride option id.
final selectedRideOptionIdProvider = StateProvider<String>((ref) => 'economy');

final selectedRideOptionProvider = Provider<RideOptionModel>((ref) {
  final id = ref.watch(selectedRideOptionIdProvider);
  final options = ref.watch(liveRideOptionsProvider);
  return options.firstWhere((o) => o.id == id, orElse: () => options.first);
});

/// Detailed fare breakdown for the selected ride option (2.7 Fare Estimation).
final fareBreakdownProvider = Provider<FareBreakdown>((ref) {
  final option = ref.watch(selectedRideOptionProvider);
  const distanceKm = 8.4;
  const distanceRate = 3200.0; // per km
  const perMinuteRate = 350.0;
  const estimatedMinutes = 18.0;

  final distanceCharge = distanceKm * distanceRate;
  final timeCharge = estimatedMinutes * perMinuteRate;
  const tollEstimate = 6000.0;
  const discount = 5000.0;
  final subtotalBeforeTax =
      (option.baseFare + distanceCharge + timeCharge + tollEstimate) * option.surgeMultiplier;
  final tax = subtotalBeforeTax * 0.02;

  return FareBreakdown(
    baseFare: option.baseFare,
    distanceCharge: distanceCharge,
    timeCharge: timeCharge,
    tollEstimate: tollEstimate,
    surgeMultiplier: option.surgeMultiplier,
    discount: discount,
    tax: tax,
  );
});
