import 'dart:io';

import 'package:ky_fnb_core/ky_fnb_core.dart';
import 'package:ky_kitchen/ky_kitchen.dart';
import 'package:ky_kitchen_sqlite/ky_kitchen_sqlite.dart';
import 'package:sqlite3/sqlite3.dart' as sq;
import 'package:test/test.dart';

void main() {
  group('SqliteKitchenDispatchStore', () {
    late SqliteKitchenDispatchStore store;

    setUp(() {
      store = SqliteKitchenDispatchStore.memory();
    });

    tearDown(() => store.close());

    test('atomically commits tickets, claim and outbox; exact replay is duplicate', () async {
      final first = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a/workspace-1',
        payloadFingerprint: 'sha256:v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final replay = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a/workspace-1',
        payloadFingerprint: 'sha256:v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14, 1),
      );

      expect(first.outcome, KitchenDispatchCommitOutcome.committed);
      expect(first.ticketIds, ['kitchen:order-1:hot']);
      expect(first.outboxEventId, isNotEmpty);
      expect(replay.outcome, KitchenDispatchCommitOutcome.duplicate);
      expect(replay.ticketIds, first.ticketIds);
      expect(replay.outboxEventId, first.outboxEventId);
      expect(store.inspect()['ticketCount'], 1);
      expect(store.inspect()['outboxPendingCount'], 1);
      final tickets = await store.listTickets(
        trustedScopeId: 'tenant-a/workspace-1',
        orderId: 'order-1',
      );
      expect(tickets.single.items.single.sourceOrderLineId, 'line-1');
      expect(tickets.single.items.single.dietaryTags, [
        FnbDietaryTag.halalFriendly,
        FnbDietaryTag.containsNuts,
      ]);
      expect(tickets.single.serviceContext?.alerts.single.critical, isTrue);
      expect(await store.listTickets(trustedScopeId: 'tenant-b'), isEmpty);
    });

    test('rolls back ticket and claim writes when outbox append fails', () async {
      final directory = await Directory.systemTemp.createTemp('kitchen-rollback-');
      addTearDown(() => directory.delete(recursive: true));
      final path = '${directory.path}/kitchen.db';
      final durable = SqliteKitchenDispatchStore(path);
      addTearDown(durable.close);
      final admin = sq.sqlite3.open(path);
      addTearDown(admin.dispose);
      admin.execute('''
        CREATE TRIGGER reject_kitchen_outbox
        BEFORE INSERT ON kitchen_dispatch_outbox
        BEGIN
          SELECT RAISE(ABORT, 'simulated outbox write failure');
        END
      ''');

      await expectLater(
        durable.commitAcceptedBatch(
          trustedScopeId: 'tenant-a',
          payloadFingerprint: 'atomic-v1',
          batch: _batch(revision: 1),
          occurredAt: DateTime.utc(2026, 12, 14),
        ),
        throwsA(isA<sq.SqliteException>()),
      );
      expect(durable.inspect()['ticketCount'], 0);
      expect(durable.inspect()['outboxPendingCount'], 0);

      admin.execute('DROP TRIGGER reject_kitchen_outbox');
      final committed = await durable.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'atomic-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      expect(committed.outcome, KitchenDispatchCommitOutcome.committed);
      expect(durable.inspect()['ticketCount'], 1);
    });

    test('rejects same scoped idempotency key with changed fingerprint', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'fingerprint-a',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final conflict = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'fingerprint-b',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      expect(conflict.outcome, KitchenDispatchCommitOutcome.idempotencyConflict);
    });

    test('scopes idempotency claims and tickets by trusted tenant scope', () async {
      final a = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'same',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final b = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-b',
        payloadFingerprint: 'same',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      expect(a.outcome, KitchenDispatchCommitOutcome.committed);
      expect(b.outcome, KitchenDispatchCommitOutcome.committed);
      expect(a.outboxEventId, isNot(b.outboxEventId));
      expect(store.inspect()['ticketCount'], 2);
    });

    test('new revision replaces queued ticket but never infers removed station cancellation', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'rev-1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final next = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'rev-2',
        batch: _batch(revision: 2),
        occurredAt: DateTime.utc(2026, 12, 14, 1),
      );
      expect(next.outcome, KitchenDispatchCommitOutcome.committed);
      expect(store.inspect()['ticketCount'], 1);
    });

    test('outbox claims are leased and stale lease tokens cannot acknowledge', () async {
      final commit = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'rev-1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final now = DateTime.utc(2026, 12, 14, 2);
      final first = await store.claim(
        workerId: 'worker-a',
        now: now,
        leaseDuration: const Duration(seconds: 5),
        limit: 10,
        maxAttempts: 3,
      );
      expect(first, hasLength(1));
      expect(first.single.event.eventId, commit.outboxEventId);

      final reclaimed = await store.claim(
        workerId: 'worker-b',
        now: now.add(const Duration(seconds: 6)),
        leaseDuration: const Duration(seconds: 5),
        limit: 10,
        maxAttempts: 3,
      );
      expect(reclaimed, hasLength(1));
      expect(reclaimed.single.leaseToken, isNot(first.single.leaseToken));
      expect(
        await store.markDelivered(
          eventId: first.single.event.eventId,
          leaseToken: first.single.leaseToken,
          deliveredAt: now.add(const Duration(seconds: 7)),
        ),
        isFalse,
      );
      expect(
        await store.markDelivered(
          eventId: reclaimed.single.event.eventId,
          leaseToken: reclaimed.single.leaseToken,
          deliveredAt: now.add(const Duration(seconds: 7)),
        ),
        isTrue,
      );
      expect(store.inspect()['outboxPendingCount'], 0);
    });

    test('bounded retries transition to dead letter', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'rev-1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final now = DateTime.utc(2026, 12, 14, 3);
      final first = (await store.claim(
        workerId: 'worker',
        now: now,
        leaseDuration: const Duration(seconds: 1),
        limit: 1,
        maxAttempts: 1,
      )).single;
      expect(
        await store.reschedule(
          eventId: first.event.eventId,
          leaseToken: first.leaseToken,
          nextAttemptAt: now,
          errorCode: 'NetworkException',
          maxAttempts: 1,
        ),
        isTrue,
      );
      expect(store.inspect()['outboxDeadLetterCount'], 1);
      expect(await store.requeueDeadLetter(first.event.eventId, at: now), isTrue);
      expect(store.inspect()['outboxPendingCount'], 1);
    });

    test('dead-letters a crashed worker after its final allowed lease', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'rev-1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final now = DateTime.utc(2026, 12, 14, 4);
      final lease = (await store.claim(
        workerId: 'worker-crash',
        now: now,
        leaseDuration: const Duration(seconds: 2),
        limit: 1,
        maxAttempts: 1,
      )).single;
      expect(lease.attempt, 1);

      final reclaimed = await store.claim(
        workerId: 'worker-recovery',
        now: now.add(const Duration(seconds: 3)),
        leaseDuration: const Duration(seconds: 2),
        limit: 1,
        maxAttempts: 1,
      );
      expect(reclaimed, isEmpty);
      expect(store.inspect()['outboxDeadLetterCount'], 1);
    });

    test('persists tickets across close and reopen', () async {
      final directory = await Directory.systemTemp.createTemp('kitchen-sqlite-');
      addTearDown(() => directory.delete(recursive: true));
      final path = '${directory.path}/kitchen.db';
      final fileStore = SqliteKitchenDispatchStore(path);
      await fileStore.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'persisted',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      fileStore.close();

      final reopened = SqliteKitchenDispatchStore(path);
      addTearDown(reopened.close);
      expect(reopened.inspect()['ticketCount'], 1);
      expect(reopened.inspect()['outboxPendingCount'], 1);
    });

    test('ticket transitions persist state and operator audit atomically', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'transition-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final command = KitchenTicketTransitionCommand(
        commandId: 'operator-intent-1',
        ticketId: 'kitchen:order-1:hot',
        action: KitchenTicketAction.startFiring,
        expectedStage: KitchenTicketStage.queued,
        expectedStateVersion: 0,
        operator: const KitchenOperatorContext(
          id: 'staff-17',
          displayName: 'Ayu',
          roleLabel: 'Grill',
          stationId: 'hot',
        ),
        occurredAt: DateTime.utc(2026, 12, 14, 5),
      );
      final applied = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: command,
      );
      expect(applied.outcome, KitchenTicketTransitionOutcome.applied);
      expect(applied.ticket?.stage, KitchenTicketStage.firing);
      expect(applied.ticket?.stateVersion, 1);

      final duplicate = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: command,
      );
      expect(duplicate.outcome, KitchenTicketTransitionOutcome.duplicate);
      expect(duplicate.ticket?.stage, KitchenTicketStage.firing);

      final history = await store.listTicketActionHistory(
        trustedScopeId: 'tenant-a',
        ticketId: command.ticketId,
      );
      expect(history, hasLength(1));
      expect(history.single.operator.id, 'staff-17');
      expect(history.single.fromStage, KitchenTicketStage.queued);
      expect(history.single.toStage, KitchenTicketStage.firing);
      expect(history.single.stateVersion, 1);
      expect(
        await store.listTicketActionHistory(
          trustedScopeId: 'tenant-b',
          ticketId: command.ticketId,
        ),
        isEmpty,
      );
      expect(
        (await store.listTickets(trustedScopeId: 'tenant-a')).single.stage,
        KitchenTicketStage.firing,
      );
    });

    test('same command ID with a different payload returns conflict', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'command-conflict-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      KitchenTicketTransitionCommand command(KitchenTicketAction action) =>
          KitchenTicketTransitionCommand(
            commandId: 'reused-intent-id',
            ticketId: 'kitchen:order-1:hot',
            action: action,
            expectedStage: KitchenTicketStage.queued,
            expectedStateVersion: 0,
            operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
            occurredAt: DateTime.utc(2026, 12, 14, 5),
          );
      final first = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: command(KitchenTicketAction.startFiring),
      );
      final conflict = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: command(KitchenTicketAction.cancel),
      );
      expect(first.outcome, KitchenTicketTransitionOutcome.applied);
      expect(conflict.outcome, KitchenTicketTransitionOutcome.idempotencyConflict);
      expect(conflict.ticket?.stage, KitchenTicketStage.firing);
      expect(
        await store.listTicketActionHistory(
          trustedScopeId: 'tenant-a',
          ticketId: 'kitchen:order-1:hot',
        ),
        hasLength(1),
      );
    });

    test('rejects stale concurrent operator commands without overwriting', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'concurrency-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      KitchenTicketTransitionCommand command(String id, KitchenTicketAction action) =>
          KitchenTicketTransitionCommand(
            commandId: id,
            ticketId: 'kitchen:order-1:hot',
            action: action,
            expectedStage: KitchenTicketStage.queued,
            expectedStateVersion: 0,
            operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
            occurredAt: DateTime.utc(2026, 12, 14, 6),
          );

      final first = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: command('intent-a', KitchenTicketAction.startFiring),
      );
      final second = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: command('intent-b', KitchenTicketAction.cancel),
      );
      expect(first.outcome, KitchenTicketTransitionOutcome.applied);
      expect(second.outcome, KitchenTicketTransitionOutcome.staleState);
      expect(second.ticket?.stage, KitchenTicketStage.firing);
      expect(
        await store.listTicketActionHistory(
          trustedScopeId: 'tenant-a',
          ticketId: 'kitchen:order-1:hot',
        ),
        hasLength(1),
      );
    });

    test('queued order revision replacement invalidates stale operator commands', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'queued-revision-1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'queued-revision-2',
        batch: _batch(revision: 2),
        occurredAt: DateTime.utc(2026, 12, 14, 1),
      );
      final stale = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: KitchenTicketTransitionCommand(
          commandId: 'old-order-revision-intent',
          ticketId: 'kitchen:order-1:hot',
          action: KitchenTicketAction.startFiring,
          expectedStage: KitchenTicketStage.queued,
          expectedStateVersion: 0,
          operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
          occurredAt: DateTime.utc(2026, 12, 14, 2),
        ),
      );
      expect(stale.outcome, KitchenTicketTransitionOutcome.staleState);
      expect(stale.ticket?.sourceOrderRevision, 2);
      expect(stale.ticket?.stage, KitchenTicketStage.queued);
      expect(stale.ticket?.stateVersion, 1);
      expect(
        await store.listTicketActionHistory(
          trustedScopeId: 'tenant-a',
          ticketId: 'kitchen:order-1:hot',
        ),
        isEmpty,
      );
    });

    test('rejects illegal stage transitions and unknown ticket scope', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'illegal-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final unavailable = await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: KitchenTicketTransitionCommand(
          commandId: 'illegal-intent',
          ticketId: 'kitchen:order-1:hot',
          action: KitchenTicketAction.serve,
          expectedStage: KitchenTicketStage.queued,
          expectedStateVersion: 0,
          operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
          occurredAt: DateTime.utc(2026, 12, 14, 7),
        ),
      );
      final missing = await store.transitionTicket(
        trustedScopeId: 'tenant-b',
        command: KitchenTicketTransitionCommand(
          commandId: 'missing-intent',
          ticketId: 'kitchen:order-1:hot',
          action: KitchenTicketAction.startFiring,
          expectedStage: KitchenTicketStage.queued,
          expectedStateVersion: 0,
          operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
          occurredAt: DateTime.utc(2026, 12, 14, 7),
        ),
      );
      expect(unavailable.outcome, KitchenTicketTransitionOutcome.unavailable);
      expect(missing.outcome, KitchenTicketTransitionOutcome.ticketNotFound);
      expect(
        await store.listTicketActionHistory(
          trustedScopeId: 'tenant-a',
          ticketId: 'kitchen:order-1:hot',
        ),
        isEmpty,
      );
    });
    test('queries tickets by trusted scope, order and station', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a/workspace-1',
        payloadFingerprint: 'query-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );

      final all = await store.listTickets(
        trustedScopeId: 'tenant-a/workspace-1',
      );
      final byOrder = await store.listTickets(
        trustedScopeId: 'tenant-a/workspace-1',
        orderId: 'order-1',
      );
      final byStation = await store.listTickets(
        trustedScopeId: 'tenant-a/workspace-1',
        stationId: 'hot',
      );
      final wrongStation = await store.listTickets(
        trustedScopeId: 'tenant-a/workspace-1',
        stationId: 'cold',
      );
      final wrongScope = await store.listTickets(
        trustedScopeId: 'tenant-b/workspace-1',
      );

      expect(all, hasLength(1));
      expect(byOrder.single.id, all.single.id);
      expect(byStation.single.stationId, 'hot');
      expect(wrongStation, isEmpty);
      expect(wrongScope, isEmpty);
    });
    test('journals dispatch and transition snapshots in ordered scope cursors', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'journal-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final firstCursor = await store.currentCursor(trustedScopeId: 'tenant-a');
      expect(firstCursor.position, 1);
      final firstPage = await store.replayAfter(
        trustedScopeId: 'tenant-a',
        cursor: const KitchenTicketSyncCursor(trustedScopeId: 'tenant-a', position: 0),
        limit: 1,
      );
      expect(firstPage.events, hasLength(1));
      expect(firstPage.events.single.ticket.id, 'kitchen:order-1:hot');
      expect(firstPage.events.single.cursorPosition, 1);
      expect(firstPage.hasMore, isFalse);

      final command = KitchenTicketTransitionCommand(
        commandId: 'journal-transition',
        ticketId: 'kitchen:order-1:hot',
        action: KitchenTicketAction.startFiring,
        expectedStage: KitchenTicketStage.queued,
        expectedStateVersion: 0,
        operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
        occurredAt: DateTime.utc(2026, 12, 14, 1),
      );
      await store.transitionTicket(trustedScopeId: 'tenant-a', command: command);
      final afterTransition = await store.replayAfter(
        trustedScopeId: 'tenant-a',
        cursor: firstCursor,
        limit: 1,
      );
      expect(afterTransition.events, hasLength(1));
      expect(afterTransition.events.single.ticket.stage, KitchenTicketStage.firing);
      expect(afterTransition.events.single.ticket.stateVersion, 1);
      expect(afterTransition.events.single.cursorPosition, 2);
      expect(afterTransition.hasMore, isFalse);
    });

    test('rolls back ticket and cursor writes when sync journal append fails', () async {
      final directory = await Directory.systemTemp.createTemp('kitchen-journal-rollback-');
      addTearDown(() => directory.delete(recursive: true));
      final path = '${directory.path}/kitchen.db';
      final durable = SqliteKitchenDispatchStore(path);
      addTearDown(durable.close);
      final admin = sq.sqlite3.open(path);
      addTearDown(admin.dispose);
      admin.execute('''
        CREATE TRIGGER reject_kitchen_sync_event
        BEFORE INSERT ON kitchen_ticket_sync_event
        BEGIN
          SELECT RAISE(ABORT, 'simulated sync journal failure');
        END
      ''');
      await expectLater(
        durable.commitAcceptedBatch(
          trustedScopeId: 'tenant-a',
          payloadFingerprint: 'journal-atomic-v1',
          batch: _batch(revision: 1),
          occurredAt: DateTime.utc(2026, 12, 14),
        ),
        throwsA(isA<sq.SqliteException>()),
      );
      expect(durable.inspect()['ticketCount'], 0);
      expect(durable.inspect()['outboxPendingCount'], 0);
      expect(durable.inspect()['syncEventCount'], 0);
      expect((await durable.currentCursor(trustedScopeId: 'tenant-a')).position, 0);
      admin.execute('DROP TRIGGER reject_kitchen_sync_event');
      final committed = await durable.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'journal-atomic-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      expect(committed.outcome, KitchenDispatchCommitOutcome.committed);
      expect((await durable.currentCursor(trustedScopeId: 'tenant-a')).position, 1);
    });

    test('exact dispatch replay does not append another sync event', () async {
      final batch = _batch(revision: 1);
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'journal-replay-v1',
        batch: batch,
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      final duplicate = await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'journal-replay-v1',
        batch: batch,
        occurredAt: DateTime.utc(2026, 12, 14, 1),
      );
      expect(duplicate.outcome, KitchenDispatchCommitOutcome.duplicate);
      expect((await store.currentCursor(trustedScopeId: 'tenant-a')).position, 1);
    });

    test('replay is scope isolated and expired cursors require a fresh snapshot', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'journal-retention-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      expect((await store.currentCursor(trustedScopeId: 'tenant-b')).position, 0);
      expect(
        (await store.replayAfter(
          trustedScopeId: 'tenant-b',
          cursor: const KitchenTicketSyncCursor(trustedScopeId: 'tenant-b', position: 0),
          limit: 10,
        )).events,
        isEmpty,
      );
      await store.pruneSyncEventsBefore(
        trustedScopeId: 'tenant-a',
        firstRetainedPosition: 2,
      );
      final expired = await store.replayAfter(
        trustedScopeId: 'tenant-a',
        cursor: const KitchenTicketSyncCursor(trustedScopeId: 'tenant-a', position: 0),
        limit: 10,
      );
      expect(expired.cursorExpired, isTrue);
      expect(expired.events, isEmpty);
      expect(expired.nextCursor.position, 0);
      final current = await store.replayAfter(
        trustedScopeId: 'tenant-a',
        cursor: const KitchenTicketSyncCursor(trustedScopeId: 'tenant-a', position: 1),
        limit: 10,
      );
      expect(current.cursorExpired, isFalse);
      expect(current.events, isEmpty);
    });

    test('durable sync journal survives closing and reopening the database', () async {
      final directory = await Directory.systemTemp.createTemp('kitchen-sync-journal-');
      addTearDown(() => directory.delete(recursive: true));
      final path = '${directory.path}/kitchen.db';
      final first = SqliteKitchenDispatchStore(path);
      await first.commitAcceptedBatch(
        trustedScopeId: 'tenant-a',
        payloadFingerprint: 'journal-restart-v1',
        batch: _batch(revision: 1),
        occurredAt: DateTime.utc(2026, 12, 14),
      );
      first.close();

      final reopened = SqliteKitchenDispatchStore(path);
      addTearDown(reopened.close);
      final page = await reopened.replayAfter(
        trustedScopeId: 'tenant-a',
        cursor: const KitchenTicketSyncCursor(trustedScopeId: 'tenant-a', position: 0),
        limit: 10,
      );
      expect(page.events, hasLength(1));
      expect(page.nextCursor.position, 1);
    });
    test('snapshot tickets and cursor share one committed SQLite view', () async {
      await store.commitAcceptedBatch(
        trustedScopeId: 'tenant-a', payloadFingerprint: 'snapshot-cursor-v1',
        batch: _batch(revision: 1), occurredAt: DateTime.utc(2026, 12, 14),
      );
      final before = await store.loadSnapshot(trustedScopeId: 'tenant-a');
      expect(before.cursor.position, 1);
      expect(before.tickets.single.stateVersion, 0);
      await store.transitionTicket(
        trustedScopeId: 'tenant-a',
        command: KitchenTicketTransitionCommand(
          commandId: 'snapshot-transition', ticketId: 'kitchen:order-1:hot',
          action: KitchenTicketAction.startFiring, expectedStage: KitchenTicketStage.queued,
          expectedStateVersion: 0,
          operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
          occurredAt: DateTime.utc(2026, 12, 14, 1),
        ),
      );
      final after = await store.loadSnapshot(trustedScopeId: 'tenant-a');
      expect(after.cursor.position, 2);
      expect(after.tickets.single.stage, KitchenTicketStage.firing);
      expect(after.tickets.single.stateVersion, 1);
    });

  });
}

KitchenOrderDispatchBatch _batch({required int revision}) {
  final order = AcceptedCommerceOrderSnapshot(
    orderId: 'order-1',
    revision: revision,
    customerLabel: 'Guest',
    dueAt: DateTime.utc(2026, 12, 14, 12),
    serviceContext: const FnbServiceContext(
      guestName: 'Guest A',
      partySize: 2,
      vip: true,
      alerts: [
        FnbServiceAlert(
          type: FnbServiceAlertType.allergy,
          label: 'Peanuts',
          critical: true,
        ),
      ],
    ),
    lines: [
      KitchenOrderLineSnapshot(
        id: 'line-1',
        productId: 'product-1',
        menuItemId: 'menu-1',
        name: 'Nasi goreng',
        quantity: 1,
        stationId: 'hot',
        stationName: 'Hot kitchen',
        modifiers: const ['no chili'],
        dietaryTags: const [FnbDietaryTag.halalFriendly, FnbDietaryTag.containsNuts],
        notes: 'Check allergy with guest',
      ),
    ],
  );
  return KitchenOrderDispatchBatch.fromAcceptedOrder(order);
}
