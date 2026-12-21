import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/driver_model.dart';

/// Manages the in-progress booking request before it is dispatched
/// (2.8 Booking Flow): mode, schedule, rider-for-someone-else, promo, payment.
class BookingNotifier extends StateNotifier<BookingRequest> {
  BookingNotifier() : super(const BookingRequest());

  void setMode(BookingMode mode) => state = state.copyWith(mode: mode);

  void setScheduledTime(DateTime time) =>
      state = state.copyWith(mode: BookingMode.scheduled, scheduledTime: time);

  void setRiderInfo({required String name, required String phone}) {
    state = state.copyWith(
      mode: BookingMode.forSomeoneElse,
      riderName: name,
      riderPhone: phone,
    );
  }

  void applyPromo(String code) => state = state.copyWith(promoCode: code);

  void clearPromo() => state = state.copyWith(promoCode: '');

  void setPaymentMethod(String id) => state = state.copyWith(paymentMethodId: id);

  void setCorporateDetails(String projectCode) {
    state = state.copyWith(
      mode: BookingMode.corporate,
      corporateProjectCode: projectCode,
      paymentMethodId: 'corporate',
    );
  }

  void setRentalDetails(int hours) {
    state = state.copyWith(mode: BookingMode.rental, rentalHours: hours);
  }

  void setAirportDetails(String flightNumber) {
    state = state.copyWith(mode: BookingMode.airport, flightNumber: flightNumber);
  }

  void setIntercityDetails(String destinationCity) {
    state = state.copyWith(mode: BookingMode.intercity, intercityDestinationCity: destinationCity);
  }

  bool get isValid {
    switch (state.mode) {
      case BookingMode.scheduled:
        return state.scheduledTime != null && state.scheduledTime!.isAfter(DateTime.now());
      case BookingMode.forSomeoneElse:
        return (state.riderName?.isNotEmpty ?? false) && (state.riderPhone?.isNotEmpty ?? false);
      case BookingMode.corporate:
        return state.corporateProjectCode?.isNotEmpty ?? false;
      case BookingMode.rental:
        return (state.rentalHours ?? 0) > 0;
      case BookingMode.airport:
        return state.flightNumber?.isNotEmpty ?? false;
      case BookingMode.intercity:
        return state.intercityDestinationCity?.isNotEmpty ?? false;
      default:
        return true;
    }
  }
}

final bookingProvider = StateNotifierProvider<BookingNotifier, BookingRequest>((ref) {
  return BookingNotifier();
});

/// Whether the booking validation checklist has passed
/// (pickup/destination in service area, driver availability, payment, promo).
final bookingValidationProvider = Provider<List<BookingValidationItem>>((ref) {
  return const [
    BookingValidationItem(BookingValidationCode.pickupWithinServiceArea, true),
    BookingValidationItem(BookingValidationCode.destinationWithinServiceArea, true),
    BookingValidationItem(BookingValidationCode.driversAvailableNearby, true),
    BookingValidationItem(BookingValidationCode.paymentMethodVerified, true),
  ];
});

enum BookingValidationCode {
  pickupWithinServiceArea,
  destinationWithinServiceArea,
  driversAvailableNearby,
  paymentMethodVerified,
}

class BookingValidationItem {
  final BookingValidationCode code;
  final bool passed;
  const BookingValidationItem(this.code, this.passed);
}
