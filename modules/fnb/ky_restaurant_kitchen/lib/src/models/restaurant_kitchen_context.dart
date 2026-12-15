import 'package:ky_fnb_core/ky_fnb_core.dart';

/// Restaurant-owned context attached by the host when routing an accepted
/// Commerce order into Kitchen. All identifiers are opaque domain references.
class RestaurantKitchenContext {
  RestaurantKitchenContext({
    required this.restaurantId,
    required this.serviceSessionId,
    required this.orderId,
    this.tableId,
    this.reservationId,
    this.courseId,
    this.guestName,
    this.partySize,
    this.reservationTime,
    this.isVip = false,
    this.occasion,
    this.notes,
  }) {
    _requireValue(restaurantId, 'restaurantId');
    _requireValue(serviceSessionId, 'serviceSessionId');
    _requireValue(orderId, 'orderId');
    _validateOptional(tableId, 'tableId');
    _validateOptional(reservationId, 'reservationId');
    _validateOptional(courseId, 'courseId');
    _validateOptional(guestName, 'guestName');
    if (partySize != null && partySize! <= 0) {
      throw ArgumentError.value(partySize, 'partySize', 'Must be positive.');
    }
  }

  final String restaurantId;
  final String serviceSessionId;
  final String orderId;
  final String? tableId;
  final String? reservationId;
  final String? courseId;
  final String? guestName;
  final int? partySize;
  final DateTime? reservationTime;
  final bool isVip;
  final String? occasion;
  final String? notes;

  /// Shared, vertical-neutral guest context understood by Kitchen and other
  /// F&B capabilities. Restaurant IDs remain in this integration package.
  FnbServiceContext toFnbServiceContext() => FnbServiceContext(
    guestName: guestName,
    partySize: partySize,
    reservationTime: reservationTime,
    vip: isVip,
    occasion: occasion,
    notes: notes,
  );
}

void _requireValue(String value, String name) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, name, 'Must not be blank.');
  }
}

void _validateOptional(String? value, String name) {
  if (value != null && value.trim().isEmpty) {
    throw ArgumentError.value(value, name, 'Use null when not supplied.');
  }
}
