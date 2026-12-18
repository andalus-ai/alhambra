/// Explicit association between a Restaurant service session and a Kitchen
/// ticket created from a Commerce order. This is an integration record, not
/// ownership of either aggregate.
class RestaurantKitchenTicketLink {
  RestaurantKitchenTicketLink({
    required this.restaurantId,
    required this.serviceSessionId,
    required this.orderId,
    required this.ticketId,
    required this.orderRevision,
    this.tableId,
    this.reservationId,
    this.courseId,
  }) {
    for (final entry in <String, String>{
      'restaurantId': restaurantId,
      'serviceSessionId': serviceSessionId,
      'orderId': orderId,
      'ticketId': ticketId,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        throw ArgumentError.value(entry.value, entry.key, 'Must not be blank.');
      }
    }
    if (orderRevision < 0) {
      throw ArgumentError.value(orderRevision, 'orderRevision');
    }
    for (final entry in <String?, String>{
      tableId: 'tableId',
      reservationId: 'reservationId',
      courseId: 'courseId',
    }.entries) {
      if (entry.key != null && entry.key!.trim().isEmpty) {
        throw ArgumentError.value(entry.key, entry.value);
      }
    }
  }

  final String restaurantId;
  final String serviceSessionId;
  final String orderId;
  final String ticketId;
  final int orderRevision;
  final String? tableId;
  final String? reservationId;
  final String? courseId;
}
