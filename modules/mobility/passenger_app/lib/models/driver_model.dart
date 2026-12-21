import 'package:alhambra_mobility_ride/alhambra_mobility_ride.dart';

export 'package:alhambra_mobility_ride/alhambra_mobility_ride.dart'
    show RideStatus;

/// Driver + vehicle info shown during matching & ride monitoring (2.9 / 2.10).
class DriverModel {
  final String id;
  final String name;
  final double rating;
  final int totalTrips;
  final String vehicleModel;
  final String vehicleColor;
  final String plateNumber;
  final String photoInitials;
  final int etaMinutes;

  const DriverModel({
    required this.id,
    required this.name,
    required this.rating,
    required this.totalTrips,
    required this.vehicleModel,
    required this.vehicleColor,
    required this.plateNumber,
    required this.photoInitials,
    required this.etaMinutes,
  });
}

/// Booking-flow level state (2.8 Booking Flow).
enum BookingMode { now, scheduled, repeatPrevious, forSomeoneElse, shared, corporate, rental, airport, intercity }

class BookingRequest {
  final BookingMode mode;
  final DateTime? scheduledTime;
  final String? riderName; // for "book for someone else"
  final String? riderPhone;
  final String? promoCode;
  final String paymentMethodId;
  final String? corporateProjectCode;
  final int? rentalHours;
  final String? flightNumber;
  final String? intercityDestinationCity;

  const BookingRequest({
    this.mode = BookingMode.now,
    this.scheduledTime,
    this.riderName,
    this.riderPhone,
    this.promoCode,
    this.paymentMethodId = 'cash',
    this.corporateProjectCode,
    this.rentalHours,
    this.flightNumber,
    this.intercityDestinationCity,
  });

  BookingRequest copyWith({
    BookingMode? mode,
    DateTime? scheduledTime,
    String? riderName,
    String? riderPhone,
    String? promoCode,
    String? paymentMethodId,
    String? corporateProjectCode,
    int? rentalHours,
    String? flightNumber,
    String? intercityDestinationCity,
  }) {
    return BookingRequest(
      mode: mode ?? this.mode,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      riderName: riderName ?? this.riderName,
      riderPhone: riderPhone ?? this.riderPhone,
      promoCode: promoCode ?? this.promoCode,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId,
      corporateProjectCode: corporateProjectCode ?? this.corporateProjectCode,
      rentalHours: rentalHours ?? this.rentalHours,
      flightNumber: flightNumber ?? this.flightNumber,
      intercityDestinationCity: intercityDestinationCity ?? this.intercityDestinationCity,
    );
  }
}

/// Presentation labels remain in the Passenger host; lifecycle ownership is
/// re-exported from the reusable Ride capability.
extension RideStatusX on RideStatus {
  String get label {
    switch (this) {
      case RideStatus.searching:
        return 'Finding your driver…';
      case RideStatus.driverAssigned:
        return 'Driver assigned';
      case RideStatus.driverArriving:
        return 'Driver is on the way';
      case RideStatus.driverWaiting:
        return 'Driver has arrived';
      case RideStatus.pickedUp:
        return 'You have been picked up';
      case RideStatus.enRoute:
        return 'En route to destination';
      case RideStatus.arrived:
        return 'Arrived at destination';
      case RideStatus.cancelled:
        return 'Ride cancelled';
    }
  }
}
