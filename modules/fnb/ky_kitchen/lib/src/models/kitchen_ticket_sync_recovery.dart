import 'kitchen_ticket_sync.dart';
import 'kitchen_ticket_sync_replay.dart';

/// Host-owned durable checkpoint storage for one authorized Kitchen scope.
abstract interface class KitchenTicketSyncCheckpointPort {
  Future<KitchenTicketSyncCursor?> loadCheckpoint({required String trustedScopeId});

  /// Compare-and-set: advance only when the stored cursor equals [expected].
  Future<bool> advanceCheckpoint({
    required KitchenTicketSyncCursor expected,
    required KitchenTicketSyncCursor next,
  });

  /// Call only after applying a fresh authorized snapshot consistent with cursor.
  Future<void> replaceCheckpointAfterSnapshot({
    required String trustedScopeId,
    required KitchenTicketSyncCursor snapshotCursor,
  });
}

enum KitchenTicketSyncRecoveryStatus {
  complete,
  pageLimitReached,
  cursorExpired,
  checkpointConflict,
}

class KitchenTicketSyncRecoveryResult {
  const KitchenTicketSyncRecoveryResult({
    required this.status,
    required this.nextCursor,
    required this.eventsApplied,
    required this.pagesRead,
  });
  final KitchenTicketSyncRecoveryStatus status;
  final KitchenTicketSyncCursor nextCursor;
  final int eventsApplied;
  final int pagesRead;
}

/// Sequential at-least-once replay. Apply handlers must be idempotent.
/// The host owns live subscriptions, buffering, authorization and snapshots.
class KitchenTicketSyncRecoveryRunner {
  const KitchenTicketSyncRecoveryRunner({
    required KitchenTicketSyncReplayPort replayPort,
    required KitchenTicketSyncCheckpointPort checkpointPort,
  }) : _replayPort = replayPort, _checkpointPort = checkpointPort;

  final KitchenTicketSyncReplayPort _replayPort;
  final KitchenTicketSyncCheckpointPort _checkpointPort;

  Future<KitchenTicketSyncRecoveryResult> recover({
    required String trustedScopeId,
    required Future<void> Function(KitchenTicketSyncEvent event) applyEvent,
    int pageSize = 100,
    int maxPages = 20,
  }) async {
    if (trustedScopeId.trim().isEmpty || trustedScopeId != trustedScopeId.trim()) {
      throw ArgumentError.value(trustedScopeId, 'trustedScopeId');
    }
    if (pageSize < 1 || pageSize > 500) throw ArgumentError.value(pageSize, 'pageSize');
    if (maxPages < 1) throw ArgumentError.value(maxPages, 'maxPages');

    var cursor = await _checkpointPort.loadCheckpoint(trustedScopeId: trustedScopeId) ??
        KitchenTicketSyncCursor(trustedScopeId: trustedScopeId, position: 0);
    if (cursor.trustedScopeId != trustedScopeId || cursor.position < 0) {
      throw StateError('Stored Kitchen checkpoint does not match trusted scope.');
    }

    var applied = 0;
    var pages = 0;
    while (pages < maxPages) {
      final page = await _replayPort.replayAfter(
        trustedScopeId: trustedScopeId, cursor: cursor, limit: pageSize,
      );
      pages++;
      if (page.nextCursor.trustedScopeId != trustedScopeId) {
        throw StateError('Replay adapter returned a cursor for another scope.');
      }
      if (page.cursorExpired) {
        return KitchenTicketSyncRecoveryResult(
          status: KitchenTicketSyncRecoveryStatus.cursorExpired,
          nextCursor: cursor, eventsApplied: applied, pagesRead: pages,
        );
      }
      for (final event in page.events) {
        final position = event.cursorPosition;
        if (event.trustedScopeId != trustedScopeId ||
            position == null || position <= cursor.position) {
          throw StateError('Replay adapter returned an invalid or stale event.');
        }
        await applyEvent(event);
        final next = KitchenTicketSyncCursor(
          trustedScopeId: trustedScopeId, position: position,
        );
        if (!await _checkpointPort.advanceCheckpoint(expected: cursor, next: next)) {
          return KitchenTicketSyncRecoveryResult(
            status: KitchenTicketSyncRecoveryStatus.checkpointConflict,
            nextCursor: cursor, eventsApplied: applied, pagesRead: pages,
          );
        }
        cursor = next;
        applied++;
      }
      if (!page.hasMore) {
        return KitchenTicketSyncRecoveryResult(
          status: KitchenTicketSyncRecoveryStatus.complete,
          nextCursor: cursor, eventsApplied: applied, pagesRead: pages,
        );
      }
      if (page.events.isEmpty || page.nextCursor.position != cursor.position) {
        throw StateError('Replay page did not advance its durable cursor.');
      }
    }
    return KitchenTicketSyncRecoveryResult(
      status: KitchenTicketSyncRecoveryStatus.pageLimitReached,
      nextCursor: cursor, eventsApplied: applied, pagesRead: pages,
    );
  }
}


/// Host-owned mutual exclusion for durable recovery of one trusted scope.
///
/// Every session instance that can touch the same scope must receive the same
/// coordinator. Implementations used by multiple processes/workers must use a
/// distributed or database-backed lock with bounded acquisition and crash
/// recovery; an isolate-local mutex is not sufficient across processes.
/// The action must run to completion or fail without silently releasing the
/// lock while durable work is still in flight.
abstract interface class KitchenTicketSyncScopeCoordinator {
  Future<T> runExclusive<T>({
    required String trustedScopeId,
    required Future<T> Function() action,
  });
}
