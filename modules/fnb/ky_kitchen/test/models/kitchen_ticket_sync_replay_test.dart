import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('cursor is scope-bound and value comparable', () {
    expect(
      const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 4),
      const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 4),
    );
    expect(
      const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 4),
      isNot(const KitchenTicketSyncCursor(trustedScopeId: 'scope-b', position: 4)),
    );
  });

  test('replay page defensively copies events and validates positions', () {
    final source = [_event('event-1', 3), _event('event-2', 5)];
    final page = KitchenTicketSyncReplayPage(
      events: source,
      nextCursor: const KitchenTicketSyncCursor(
        trustedScopeId: 'scope-a',
        position: 5,
      ),
      hasMore: false,
      cursorExpired: false,
    );
    source.clear();
    expect(page.events, hasLength(2));
    expect(page.events.last.cursorPosition, 5);
    expect(
      () => page.events.clear(),
      throwsUnsupportedError,
    );
  });

  test('rejects non-monotonic, cross-scope and unsequenced replay events', () {
    expect(
      () => KitchenTicketSyncReplayPage(
        events: [_event('event-1', 5), _event('event-2', 4)],
        nextCursor: const KitchenTicketSyncCursor(
          trustedScopeId: 'scope-a',
          position: 4,
        ),
        hasMore: false,
        cursorExpired: false,
      ),
      throwsArgumentError,
    );
    expect(
      () => KitchenTicketSyncReplayPage(
        events: [_event('event-1', 1, scope: 'scope-b')],
        nextCursor: const KitchenTicketSyncCursor(
          trustedScopeId: 'scope-a',
          position: 1,
        ),
        hasMore: false,
        cursorExpired: false,
      ),
      throwsArgumentError,
    );
    expect(
      () => KitchenTicketSyncReplayPage(
        events: [_event('event-1', null)],
        nextCursor: const KitchenTicketSyncCursor(
          trustedScopeId: 'scope-a',
          position: 1,
        ),
        hasMore: false,
        cursorExpired: false,
      ),
      throwsArgumentError,
    );
  });

  test('expired cursor cannot return partial events', () {
    expect(
      () => KitchenTicketSyncReplayPage(
        events: [_event('event-1', 1)],
        nextCursor: const KitchenTicketSyncCursor(
          trustedScopeId: 'scope-a',
          position: 1,
        ),
        hasMore: false,
        cursorExpired: true,
      ),
      throwsArgumentError,
    );
  });

  test('non-terminal page must make progress', () {
    expect(
      () => KitchenTicketSyncReplayPage(
        events: const [],
        nextCursor: const KitchenTicketSyncCursor(
          trustedScopeId: 'scope-a',
          position: 0,
        ),
        hasMore: true,
        cursorExpired: false,
      ),
      throwsArgumentError,
    );
  });
}

KitchenTicketSyncEvent _event(String id, int? position, {String scope = 'scope-a'}) =>
    KitchenTicketSyncEvent(
      eventId: id,
      trustedScopeId: scope,
      ticket: KitchenTicket(
        id: 'ticket-1',
        orderId: 'order-1',
        stationId: 'hot',
        stationName: 'Hot',
        customerLabel: 'Guest',
        dueAt: DateTime.utc(2026, 12, 15),
        stage: KitchenTicketStage.queued,
        items: const [],
      ),
      occurredAt: DateTime.utc(2026, 12, 15),
      cursorPosition: position,
    );
