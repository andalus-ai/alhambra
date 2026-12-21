import 'package:flutter/material.dart';

/// A ride tier the passenger can pick from (2.6 Ride Discovery).
class RideOptionModel {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final int capacity;
  final int etaMinutes;
  final double baseFare;
  final double surgeMultiplier;
  final bool isAccessible;
  final bool isEcoFriendly;

  const RideOptionModel({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.capacity,
    required this.etaMinutes,
    required this.baseFare,
    this.surgeMultiplier = 1.0,
    this.isAccessible = false,
    this.isEcoFriendly = false,
  });

  double get estimatedFare => baseFare * surgeMultiplier;
}

/// Detailed fare breakdown (2.7 Fare Estimation).
class FareBreakdown {
  final double baseFare;
  final double distanceCharge;
  final double timeCharge;
  final double tollEstimate;
  final double waitingFee;
  final double surgeMultiplier;
  final double discount;
  final double tax;

  const FareBreakdown({
    required this.baseFare,
    required this.distanceCharge,
    required this.timeCharge,
    this.tollEstimate = 0,
    this.waitingFee = 0,
    this.surgeMultiplier = 1.0,
    this.discount = 0,
    required this.tax,
  });

  double get subtotal => (baseFare + distanceCharge + timeCharge + tollEstimate + waitingFee) * surgeMultiplier;

  double get total => (subtotal - discount + tax).clamp(0, double.infinity);
}
