import 'package:flutter_test/flutter_test.dart';
import 'package:ky_fnb_core/ky_fnb_core.dart';
import 'package:ky_restaurant_kitchen/ky_restaurant_kitchen.dart';

void main() {
  test('maps guest context without leaking restaurant references', () {
    final context = RestaurantKitchenContext(
      restaurantId: 'restaurant-1',
      serviceSessionId: 'session-7',
      orderId: 'order-9',
      tableId: 'table-2',
      reservationId: 'reservation-4',
      courseId: 'course-main',
      guestName: 'Ayu',
      partySize: 3,
      isVip: true,
      occasion: 'Anniversary',
    );

    final shared = context.toFnbServiceContext();
    expect(shared, isA<FnbServiceContext>());
    expect(shared.guestName, 'Ayu');
    expect(shared.partySize, 3);
    expect(shared.vip, isTrue);
    expect(shared.occasion, 'Anniversary');
    expect(shared.reservationTime, isNull);
  });

  test('allows walk-in and takeaway contexts without table/reservation', () {
    final context = RestaurantKitchenContext(
      restaurantId: 'restaurant-1',
      serviceSessionId: 'counter-session',
      orderId: 'order-10',
    );

    expect(context.tableId, isNull);
    expect(context.reservationId, isNull);
    expect(context.toFnbServiceContext().hasGuestContext, isFalse);
  });

  test('validates required identifiers and positive party size', () {
    expect(
      () => RestaurantKitchenContext(
        restaurantId: ' ',
        serviceSessionId: 'session',
        orderId: 'order',
      ),
      throwsArgumentError,
    );
    expect(
      () => RestaurantKitchenContext(
        restaurantId: 'restaurant',
        serviceSessionId: 'session',
        orderId: 'order',
        partySize: 0,
      ),
      throwsArgumentError,
    );
  });

  test('ticket link retains the exact source order revision', () {
    final link = RestaurantKitchenTicketLink(
      restaurantId: 'restaurant',
      serviceSessionId: 'session',
      orderId: 'order',
      ticketId: 'ticket',
      orderRevision: 12,
      tableId: 'table',
    );

    expect(link.orderRevision, 12);
    expect(link.ticketId, 'ticket');
    expect(link.tableId, 'table');
  });
}
