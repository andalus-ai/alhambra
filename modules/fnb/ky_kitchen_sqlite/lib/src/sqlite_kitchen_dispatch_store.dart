import 'dart:convert';
import 'dart:math';

import 'package:ky_fnb_core/ky_fnb_core.dart';
import 'package:ky_kitchen/ky_kitchen.dart';
import 'package:sqlite3/sqlite3.dart' as sq;

/// Raised when an incoming order revision cannot be applied without operator
/// review. No ticket, claim or outbox row is committed when this is thrown.
final class KitchenDispatchRevisionReviewRequired implements Exception {
  const KitchenDispatchRevisionReviewRequired(this.plan);

  final KitchenOrderRevisionPlan plan;

  @override
  String toString() =>
      'Kitchen order revision requires operator review '
      '(order=${plan.orderId}, revision=${plan.incomingRevision}).';
}

/// Durable SQLite implementation of both kitchen dispatch transaction ports.
///
/// The database is host-owned: the host chooses the path, controls access,
/// backup/restore, encryption-at-rest policy and lifecycle. This adapter does
/// not derive tenant scope or authorize callers; [trustedScopeId] must come
/// from authenticated host context.
///
/// One instance owns one SQLite connection. Multiple instances/processes may
/// safely coordinate through SQLite's BEGIN IMMEDIATE lock and unique keys.
final class SqliteKitchenDispatchStore
    implements
        KitchenOrderDispatchTransactionPort,
        KitchenOrderDispatchOutboxPort,
        KitchenTicketTransitionPort,
        KitchenTicketQueryPort,
        KitchenTicketSyncReplayPort,
        KitchenTicketSyncSnapshotPort {
  SqliteKitchenDispatchStore(String path)
      : _database = sq.sqlite3.open(path) {
    _configure(path);
    _migrate();
  }

  SqliteKitchenDispatchStore.memory()
      : _database = sq.sqlite3.openInMemory() {
    _configure(':memory:');
    _migrate();
  }

  final sq.Database _database;
  bool _closed = false;

  void _configure(String path) {
    _database.execute('PRAGMA foreign_keys = ON');
    _database.execute('PRAGMA busy_timeout = 5000');
    _database.execute('PRAGMA synchronous = FULL');
    if (path != ':memory:') {
      _database.execute('PRAGMA journal_mode = WAL');
    }
  }

  void _migrate() {
    _assertOpen();
    final version =
        _database.select('PRAGMA user_version').first['user_version'] as int;
    if (version > 3) {
      throw UnsupportedError(
        'Kitchen dispatch schema version $version is newer than supported 3.',
      );
    }
    if (version == 0) _transaction(() {
      _database.execute('''
        CREATE TABLE kitchen_dispatch_claim (
          scope_id TEXT NOT NULL,
          idempotency_key TEXT NOT NULL,
          payload_fingerprint TEXT NOT NULL,
          order_id TEXT NOT NULL,
          order_revision INTEGER NOT NULL,
          event_id TEXT NOT NULL UNIQUE,
          ticket_ids_json TEXT NOT NULL,
          created_at TEXT NOT NULL,
          PRIMARY KEY (scope_id, idempotency_key)
        )
      ''');
      _database.execute('''
        CREATE TABLE kitchen_ticket (
          scope_id TEXT NOT NULL,
          ticket_id TEXT NOT NULL,
          order_id TEXT NOT NULL,
          station_id TEXT NOT NULL,
          source_order_revision INTEGER,
          stage TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          PRIMARY KEY (scope_id, ticket_id)
        )
      ''');
      _database.execute('''
        CREATE INDEX kitchen_ticket_order_scope
        ON kitchen_ticket(scope_id, order_id)
      ''');
      _database.execute('''
        CREATE TABLE kitchen_dispatch_outbox (
          event_id TEXT PRIMARY KEY,
          scope_id TEXT NOT NULL,
          idempotency_key TEXT NOT NULL,
          order_id TEXT NOT NULL,
          order_revision INTEGER NOT NULL,
          ticket_ids_json TEXT NOT NULL,
          occurred_at TEXT NOT NULL,
          state TEXT NOT NULL DEFAULT 'pending'
            CHECK (state IN ('pending', 'leased', 'delivered', 'deadLetter')),
          attempts INTEGER NOT NULL DEFAULT 0,
          available_at TEXT NOT NULL,
          lease_token TEXT,
          lease_until TEXT,
          delivered_at TEXT,
          last_error_code TEXT
        )
      ''');
      _database.execute('''
        CREATE INDEX kitchen_dispatch_outbox_ready
        ON kitchen_dispatch_outbox(state, available_at, lease_until)
      ''');
      _database.execute('PRAGMA user_version = 1');
    });
    if (version < 2) {
      _transaction(() {
        _database.execute('ALTER TABLE kitchen_ticket ADD COLUMN state_version INTEGER NOT NULL DEFAULT 0');
        _database.execute('''
          CREATE TABLE kitchen_ticket_action_audit (
            scope_id TEXT NOT NULL,
            command_id TEXT NOT NULL,
            ticket_id TEXT NOT NULL,
            order_id TEXT NOT NULL,
            action TEXT NOT NULL,
            from_stage TEXT NOT NULL,
            to_stage TEXT NOT NULL,
            state_version INTEGER NOT NULL,
            operator_id TEXT NOT NULL,
            operator_name TEXT NOT NULL,
            operator_role TEXT,
            operator_station_id TEXT,
            occurred_at TEXT NOT NULL,
            PRIMARY KEY (scope_id, command_id)
          )
        ''');
        _database.execute('CREATE INDEX kitchen_ticket_action_history ON kitchen_ticket_action_audit(scope_id, ticket_id, occurred_at DESC)');
        _database.execute('PRAGMA user_version = 2');
      });
    }
    if (version < 3) {
      _transaction(() {
        _database.execute('''
          CREATE TABLE kitchen_sync_scope_cursor (
            scope_id TEXT PRIMARY KEY,
            next_position INTEGER NOT NULL CHECK (next_position >= 1),
            first_retained_position INTEGER NOT NULL DEFAULT 1
              CHECK (first_retained_position >= 1)
          )
        ''');
        _database.execute('''
          CREATE TABLE kitchen_ticket_sync_event (
            scope_id TEXT NOT NULL,
            cursor_position INTEGER NOT NULL CHECK (cursor_position >= 1),
            event_id TEXT NOT NULL UNIQUE,
            ticket_id TEXT NOT NULL,
            occurred_at TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            PRIMARY KEY (scope_id, cursor_position)
          )
        ''');
        _database.execute('''
          CREATE INDEX kitchen_ticket_sync_event_ticket
          ON kitchen_ticket_sync_event(scope_id, ticket_id, cursor_position)
        ''');
        _database.execute('PRAGMA user_version = 3');
      });
    }
  }

  /// Diagnostics useful for host readiness and backup tooling.
  Map<String, Object?> inspect() {
    _assertOpen();
    return {
      'schemaVersion':
          _database.select('PRAGMA user_version').first['user_version'],
      'journalMode':
          _database.select('PRAGMA journal_mode').first['journal_mode'],
      'synchronous':
          _database.select('PRAGMA synchronous').first['synchronous'],
      'quickCheck':
          _database.select('PRAGMA quick_check').first.values.first,
      'ticketCount': _count('kitchen_ticket'),
      'outboxPendingCount': _countState('pending'),
      'outboxLeasedCount': _countState('leased'),
      'outboxDeadLetterCount': _countState('deadLetter'),
      'syncEventCount': _count('kitchen_ticket_sync_event'),
    };
  }

  int _count(String table) => _database
      .select('SELECT COUNT(*) AS n FROM $table')
      .first['n'] as int;

  int _countState(String state) => _database.select(
        'SELECT COUNT(*) AS n FROM kitchen_dispatch_outbox WHERE state = ?',
        [state],
      ).first['n'] as int;

  /// Reads tickets only within the caller's trusted scope. The host must
  /// authorize the scope before invoking this method.
  Future<List<KitchenTicket>> listTickets({
    required String trustedScopeId,
    String? orderId,
    String? stationId,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    if (orderId != null) _requireStable(orderId, 'orderId');
    if (stationId != null) _requireStable(stationId, 'stationId');
    _assertOpen();
    final predicates = <String>['scope_id = ?'];
    final parameters = <Object?>[trustedScopeId];
    if (orderId != null) {
      predicates.add('order_id = ?');
      parameters.add(orderId);
    }
    if (stationId != null) {
      predicates.add('station_id = ?');
      parameters.add(stationId);
    }
    final rows = _database.select(
      '''
      SELECT payload_json, state_version FROM kitchen_ticket
      WHERE ${predicates.join(' AND ')}
      ORDER BY updated_at ASC, ticket_id ASC
      ''',
      parameters,
    );
    return rows
        .map((row) => _decodeTicket(row['payload_json'] as String).copyWith(
          stateVersion: row['state_version'] as int,
        ))
        .toList(growable: false);
  }

  @override
  Future<KitchenTicketTransitionResult> transitionTicket({
    required String trustedScopeId,
    required KitchenTicketTransitionCommand command,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    _requireStable(command.commandId, 'commandId');
    _requireStable(command.ticketId, 'ticketId');
    _requireStable(command.operator.id, 'operator.id');
    _requireStable(command.operator.displayName, 'operator.displayName');
    if (command.expectedStateVersion < 0) {
      throw ArgumentError.value(command.expectedStateVersion, 'expectedStateVersion');
    }
    _assertOpen();
    return _transaction(() {
      final rows = _database.select(
        'SELECT payload_json, state_version FROM kitchen_ticket WHERE scope_id = ? AND ticket_id = ?',
        [trustedScopeId, command.ticketId],
      );
      if (rows.isEmpty) {
        return KitchenTicketTransitionResult(
          outcome: KitchenTicketTransitionOutcome.ticketNotFound,
          commandId: command.commandId,
          ticketId: command.ticketId,
        );
      }
      final version = rows.first['state_version'] as int;
      final current = _decodeTicket(rows.first['payload_json'] as String)
          .copyWith(stateVersion: version);
      final priorCommand = _database.select(
        'SELECT ticket_id, action, from_stage, state_version, operator_id, operator_name, operator_role, operator_station_id, occurred_at FROM kitchen_ticket_action_audit WHERE scope_id = ? AND command_id = ?',
        [trustedScopeId, command.commandId],
      );
      if (priorCommand.isNotEmpty) {
        final prior = priorCommand.first;
        final sameCommand =
            prior['ticket_id'] == command.ticketId &&
            prior['action'] == command.action.name &&
            prior['from_stage'] == command.expectedStage.name &&
            prior['state_version'] == command.expectedStateVersion &&
            prior['operator_id'] == command.operator.id &&
            prior['operator_name'] == command.operator.displayName &&
            prior['operator_role'] == command.operator.roleLabel &&
            prior['operator_station_id'] == command.operator.stationId &&
            prior['occurred_at'] == command.occurredAt.toUtc().toIso8601String();
        return KitchenTicketTransitionResult(
          outcome: sameCommand
              ? KitchenTicketTransitionOutcome.duplicate
              : KitchenTicketTransitionOutcome.idempotencyConflict,
          commandId: command.commandId,
          ticketId: command.ticketId,
          ticket: current,
        );
      }
      if (version != command.expectedStateVersion ||
          current.stage != command.expectedStage) {
        return KitchenTicketTransitionResult(
          outcome: KitchenTicketTransitionOutcome.staleState,
          commandId: command.commandId,
          ticketId: command.ticketId,
          ticket: current,
        );
      }
      if (!command.action.canApplyTo(current)) {
        return KitchenTicketTransitionResult(
          outcome: KitchenTicketTransitionOutcome.unavailable,
          commandId: command.commandId,
          ticketId: command.ticketId,
          ticket: current,
        );
      }
      final nextVersion = version + 1;
      final updated = command.action.applyTo(current).copyWith(
        stateVersion: nextVersion,
      );
      _database.execute(
        '''
        UPDATE kitchen_ticket
        SET stage = ?, payload_json = ?, updated_at = ?, state_version = ?
        WHERE scope_id = ? AND ticket_id = ? AND state_version = ? AND stage = ?
        ''',
        [
          updated.stage.name,
          _encodeTicket(updated),
          command.occurredAt.toUtc().toIso8601String(),
          nextVersion,
          trustedScopeId,
          command.ticketId,
          version,
          current.stage.name,
        ],
      );
      if (_database.updatedRows != 1) {
        return KitchenTicketTransitionResult(
          outcome: KitchenTicketTransitionOutcome.staleState,
          commandId: command.commandId,
          ticketId: command.ticketId,
          ticket: current,
        );
      }
      _database.execute(
        '''
        INSERT INTO kitchen_ticket_action_audit
          (scope_id, command_id, ticket_id, order_id, action, from_stage,
           to_stage, state_version, operator_id, operator_name, operator_role,
           operator_station_id, occurred_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          trustedScopeId,
          command.commandId,
          command.ticketId,
          current.orderId,
          command.action.name,
          current.stage.name,
          updated.stage.name,
          nextVersion,
          command.operator.id,
          command.operator.displayName,
          command.operator.roleLabel,
          command.operator.stationId,
          command.occurredAt.toUtc().toIso8601String(),
        ],
      );
      _appendSyncEvent(
        trustedScopeId,
        updated,
        command.occurredAt,
      );
      return KitchenTicketTransitionResult(
        outcome: KitchenTicketTransitionOutcome.applied,
        commandId: command.commandId,
        ticketId: command.ticketId,
        ticket: updated,
      );
    });
  }

  @override
  Future<List<KitchenTicketActionAuditRecord>> listTicketActionHistory({
    required String trustedScopeId,
    required String ticketId,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    _requireStable(ticketId, 'ticketId');
    _assertOpen();
    final rows = _database.select(
      '''
      SELECT * FROM kitchen_ticket_action_audit
      WHERE scope_id = ? AND ticket_id = ?
      ORDER BY state_version DESC, occurred_at DESC
      ''',
      [trustedScopeId, ticketId],
    );
    return rows.map((row) => KitchenTicketActionAuditRecord(
      commandId: row['command_id'] as String,
      ticketId: row['ticket_id'] as String,
      orderId: row['order_id'] as String,
      action: KitchenTicketAction.values.byName(row['action'] as String),
      fromStage: KitchenTicketStage.values.byName(row['from_stage'] as String),
      toStage: KitchenTicketStage.values.byName(row['to_stage'] as String),
      stateVersion: row['state_version'] as int,
      operator: KitchenOperatorContext(
        id: row['operator_id'] as String,
        displayName: row['operator_name'] as String,
        roleLabel: row['operator_role'] as String?,
        stationId: row['operator_station_id'] as String?,
      ),
      occurredAt: DateTime.parse(row['occurred_at'] as String).toUtc(),
    )).toList(growable: false);
  }

  @override
  Future<KitchenDispatchCommitResult> commitAcceptedBatch({
    required String trustedScopeId,
    required String payloadFingerprint,
    required KitchenOrderDispatchBatch batch,
    required DateTime occurredAt,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    _requireStable(payloadFingerprint, 'payloadFingerprint');
    _assertOpen();

    return _transaction(() {
      final existingClaim = _database.select(
        '''
        SELECT payload_fingerprint, event_id, ticket_ids_json
        FROM kitchen_dispatch_claim
        WHERE scope_id = ? AND idempotency_key = ?
        ''',
        [trustedScopeId, batch.idempotencyKey],
      );
      if (existingClaim.isNotEmpty) {
        final row = existingClaim.first;
        if (row['payload_fingerprint'] != payloadFingerprint) {
          return KitchenDispatchCommitResult(
            outcome: KitchenDispatchCommitOutcome.idempotencyConflict,
            ticketIds: [],
          );
        }
        return KitchenDispatchCommitResult(
          outcome: KitchenDispatchCommitOutcome.duplicate,
          ticketIds: _decodeStringList(row['ticket_ids_json'] as String),
          outboxEventId: row['event_id'] as String,
        );
      }

      final existingRows = _database.select(
        '''
        SELECT payload_json FROM kitchen_ticket
        WHERE scope_id = ? AND order_id = ?
        ''',
        [trustedScopeId, batch.orderId],
      );
      final existingTickets = existingRows
          .map((row) => _decodeTicket(row['payload_json'] as String))
          .toList(growable: false);
      final plan = KitchenOrderRevisionPlan.create(
        batch: batch,
        existingTickets: existingTickets,
      );
      if (!plan.canApplyAutomatically) {
        throw KitchenDispatchRevisionReviewRequired(plan);
      }

      // All changes occur under BEGIN IMMEDIATE. No worker can interleave a
      // competing claim/revision write between the plan and its persistence.
      for (final decision in plan.decisions) {
        switch (decision.disposition) {
          case KitchenOrderRevisionDisposition.create:
          case KitchenOrderRevisionDisposition.replaceQueued:
            final ticket = decision.incoming;
            _database.execute(
              '''
              INSERT INTO kitchen_ticket
                (scope_id, ticket_id, order_id, station_id,
                 source_order_revision, stage, payload_json, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?)
              ON CONFLICT(scope_id, ticket_id) DO UPDATE SET
                order_id = excluded.order_id,
                station_id = excluded.station_id,
                source_order_revision = excluded.source_order_revision,
                stage = excluded.stage,
                payload_json = excluded.payload_json,
                updated_at = excluded.updated_at,
                state_version = kitchen_ticket.state_version + 1
              ''',
              [
                trustedScopeId,
                ticket.id,
                ticket.orderId,
                ticket.stationId,
                ticket.sourceOrderRevision,
                ticket.stage.name,
                _encodeTicket(ticket),
                occurredAt.toUtc().toIso8601String(),
              ],
            );
          case KitchenOrderRevisionDisposition.sameRevisionReplay:
          case KitchenOrderRevisionDisposition.reviewInProgress:
          case KitchenOrderRevisionDisposition.reviewClosed:
          case KitchenOrderRevisionDisposition.rejectStale:
          case KitchenOrderRevisionDisposition.reviewLegacy:
            // Guarded above; keep exhaustive if the planner grows.
            throw KitchenDispatchRevisionReviewRequired(plan);
        }
      }

      for (final incoming in batch.tickets) {
        final rows = _database.select(
          'SELECT payload_json, state_version FROM kitchen_ticket WHERE scope_id = ? AND ticket_id = ?',
          [trustedScopeId, incoming.id],
        );
        final row = rows.single;
        final committedTicket = _decodeTicket(row['payload_json'] as String)
            .copyWith(stateVersion: row['state_version'] as int);
        _appendSyncEvent(trustedScopeId, committedTicket, occurredAt);
      }

      final ticketIds =
          batch.tickets.map((ticket) => ticket.id).toList(growable: false);
      final eventId = _newToken();
      final occurred = occurredAt.toUtc().toIso8601String();
      final idsJson = jsonEncode(ticketIds);
      _database.execute(
        '''
        INSERT INTO kitchen_dispatch_claim
          (scope_id, idempotency_key, payload_fingerprint, order_id,
           order_revision, event_id, ticket_ids_json, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          trustedScopeId,
          batch.idempotencyKey,
          payloadFingerprint,
          batch.orderId,
          batch.orderRevision,
          eventId,
          idsJson,
          occurred,
        ],
      );
      _database.execute(
        '''
        INSERT INTO kitchen_dispatch_outbox
          (event_id, scope_id, idempotency_key, order_id, order_revision,
           ticket_ids_json, occurred_at, available_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          eventId,
          trustedScopeId,
          batch.idempotencyKey,
          batch.orderId,
          batch.orderRevision,
          idsJson,
          occurred,
          occurred,
        ],
      );
      return KitchenDispatchCommitResult(
        outcome: KitchenDispatchCommitOutcome.committed,
        ticketIds: ticketIds,
        outboxEventId: eventId,
      );
    });
  }

  @override
  Future<List<KitchenDispatchOutboxLease>> claim({
    required String workerId,
    required DateTime now,
    required Duration leaseDuration,
    required int limit,
    required int maxAttempts,
  }) async {
    _requireStable(workerId, 'workerId');
    if (leaseDuration <= Duration.zero || limit < 1 || maxAttempts < 1) {
      throw ArgumentError('Invalid outbox claim limits.');
    }
    _assertOpen();
    final instant = now.toUtc();
    return _transaction(() {
      // A worker may crash after taking its final allowed attempt. Once that
      // lease expires, terminalize the row instead of leaving it leased forever.
      _database.execute(
        '''
        UPDATE kitchen_dispatch_outbox
        SET state = 'deadLetter', lease_token = NULL, lease_until = NULL,
            last_error_code = COALESCE(last_error_code, 'LeaseExpiredAtMaxAttempts')
        WHERE state = 'leased' AND lease_until <= ? AND attempts >= ?
        ''',
        [instant.toIso8601String(), maxAttempts],
      );
      final candidates = _database.select(
        '''
        SELECT * FROM kitchen_dispatch_outbox
        WHERE attempts < ?
          AND (
            (state = 'pending' AND available_at <= ?)
            OR (state = 'leased' AND lease_until <= ?)
          )
        ORDER BY available_at ASC, occurred_at ASC
        LIMIT ?
        ''',
        [
          maxAttempts,
          instant.toIso8601String(),
          instant.toIso8601String(),
          limit,
        ],
      );
      final leases = <KitchenDispatchOutboxLease>[];
      for (final row in candidates) {
        final eventId = row['event_id'] as String;
        final token = _newToken();
        final attempt = (row['attempts'] as int) + 1;
        final until = instant.add(leaseDuration);
        _database.execute(
          '''
          UPDATE kitchen_dispatch_outbox
          SET state = 'leased', attempts = ?, lease_token = ?, lease_until = ?
          WHERE event_id = ?
            AND (
              (state = 'pending' AND available_at <= ?)
              OR (state = 'leased' AND lease_until <= ?)
            )
          ''',
          [
            attempt,
            token,
            until.toIso8601String(),
            eventId,
            instant.toIso8601String(),
            instant.toIso8601String(),
          ],
        );
        if (_database.updatedRows == 0) continue;
        leases.add(
          KitchenDispatchOutboxLease(
            event: _eventFromRow(row),
            attempt: attempt,
            leaseToken: token,
            leaseUntil: until,
          ),
        );
      }
      return leases;
    });
  }

  @override
  Future<bool> markDelivered({
    required String eventId,
    required String leaseToken,
    required DateTime deliveredAt,
  }) async {
    _assertOpen();
    return _transaction(() {
      _database.execute(
        '''
        UPDATE kitchen_dispatch_outbox
        SET state = 'delivered', delivered_at = ?, lease_token = NULL,
            lease_until = NULL, last_error_code = NULL
        WHERE event_id = ? AND state = 'leased' AND lease_token = ?
        ''',
        [deliveredAt.toUtc().toIso8601String(), eventId, leaseToken],
      );
      return _database.updatedRows == 1;
    });
  }

  @override
  Future<bool> reschedule({
    required String eventId,
    required String leaseToken,
    required DateTime nextAttemptAt,
    required String errorCode,
    required int maxAttempts,
  }) async {
    _assertOpen();
    if (maxAttempts < 1) throw ArgumentError.value(maxAttempts, 'maxAttempts');
    return _transaction(() {
      final rows = _database.select(
        '''
        SELECT attempts FROM kitchen_dispatch_outbox
        WHERE event_id = ? AND state = 'leased' AND lease_token = ?
        ''',
        [eventId, leaseToken],
      );
      if (rows.isEmpty) return false;
      final attempts = rows.first['attempts'] as int;
      final dead = attempts >= maxAttempts;
      _database.execute(
        '''
        UPDATE kitchen_dispatch_outbox
        SET state = ?, available_at = ?, lease_token = NULL, lease_until = NULL,
            last_error_code = ?
        WHERE event_id = ? AND state = 'leased' AND lease_token = ?
        ''',
        [
          dead ? 'deadLetter' : 'pending',
          nextAttemptAt.toUtc().toIso8601String(),
          errorCode.length > 160 ? errorCode.substring(0, 160) : errorCode,
          eventId,
          leaseToken,
        ],
      );
      return _database.updatedRows == 1;
    });
  }

  /// Explicitly requeues one dead-letter event. This is an operator action;
  /// callers must authorize and audit it in the host before invoking it.
  Future<bool> requeueDeadLetter(String eventId, {required DateTime at}) async {
    _assertOpen();
    return _transaction(() {
      _database.execute(
        '''
        UPDATE kitchen_dispatch_outbox
        SET state = 'pending', attempts = 0, available_at = ?,
            lease_token = NULL, lease_until = NULL, last_error_code = NULL
        WHERE event_id = ? AND state = 'deadLetter'
        ''',
        [at.toUtc().toIso8601String(), eventId],
      );
      return _database.updatedRows == 1;
    });
  }

  @override
  Future<KitchenTicketSyncSnapshot> loadSnapshot({
    required String trustedScopeId,
    String? stationId,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    if (stationId != null) _requireStable(stationId, 'stationId');
    _assertOpen();
    return _transaction(() {
      final predicates = <String>['scope_id = ?'];
      final parameters = <Object?>[trustedScopeId];
      if (stationId != null) {
        predicates.add('station_id = ?');
        parameters.add(stationId);
      }
      final rows = _database.select(
        'SELECT payload_json, state_version FROM kitchen_ticket WHERE ${predicates.join(' AND ')} ORDER BY updated_at ASC, ticket_id ASC',
        parameters,
      );
      final tickets = rows.map((row) => _decodeTicket(row['payload_json'] as String).copyWith(
        stateVersion: row['state_version'] as int,
      )).toList(growable: false);
      final cursorRows = _database.select(
        'SELECT next_position FROM kitchen_sync_scope_cursor WHERE scope_id = ?',
        [trustedScopeId],
      );
      final position = cursorRows.isEmpty
          ? 0
          : (cursorRows.single['next_position'] as int) - 1;
      return KitchenTicketSyncSnapshot(
        tickets: tickets,
        cursor: KitchenTicketSyncCursor(
          trustedScopeId: trustedScopeId,
          position: position,
        ),
        capturedAt: DateTime.now().toUtc(),
      );
    });
  }

  @override
  Future<KitchenTicketSyncCursor> currentCursor({
    required String trustedScopeId,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    _assertOpen();
    final rows = _database.select(
      'SELECT next_position FROM kitchen_sync_scope_cursor WHERE scope_id = ?',
      [trustedScopeId],
    );
    final position = rows.isEmpty ? 0 : (rows.single['next_position'] as int) - 1;
    return KitchenTicketSyncCursor(
      trustedScopeId: trustedScopeId,
      position: position,
    );
  }

  @override
  Future<KitchenTicketSyncReplayPage> replayAfter({
    required String trustedScopeId,
    required KitchenTicketSyncCursor cursor,
    required int limit,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    if (cursor.trustedScopeId != trustedScopeId) {
      throw ArgumentError('Replay cursor belongs to a different trusted scope.');
    }
    if (cursor.position < 0 || limit < 1 || limit > 500) {
      throw ArgumentError('Replay cursor or page limit is invalid (1..500).');
    }
    _assertOpen();
    // Read the retention floor, high-water mark and event page from one
    // consistent SQLite snapshot while preventing concurrent retention writes.
    return _transaction(() {
      final scopeRows = _database.select(
        'SELECT next_position, first_retained_position FROM kitchen_sync_scope_cursor WHERE scope_id = ?',
        [trustedScopeId],
      );
      if (scopeRows.isEmpty) {
        if (cursor.position != 0) {
          throw ArgumentError('Replay cursor is ahead of the scope high-water mark.');
        }
        return KitchenTicketSyncReplayPage(
          events: const [],
          nextCursor: cursor,
          hasMore: false,
          cursorExpired: false,
        );
      }
      final scope = scopeRows.single;
      final highWater = (scope['next_position'] as int) - 1;
      final firstRetained = scope['first_retained_position'] as int;
      if (cursor.position > highWater) {
        throw ArgumentError('Replay cursor is ahead of the scope high-water mark.');
      }
      if (cursor.position < firstRetained - 1) {
        return KitchenTicketSyncReplayPage(
          events: const [],
          nextCursor: cursor,
          hasMore: false,
          cursorExpired: true,
        );
      }
      final rows = _database.select(
        '''
        SELECT event_id, scope_id, cursor_position, occurred_at, payload_json
        FROM kitchen_ticket_sync_event
        WHERE scope_id = ? AND cursor_position > ? AND cursor_position <= ?
        ORDER BY cursor_position ASC
        LIMIT ?
        ''',
        [trustedScopeId, cursor.position, highWater, limit],
      );
      final events = rows.map((row) => KitchenTicketSyncEvent(
        eventId: row['event_id'] as String,
        trustedScopeId: row['scope_id'] as String,
        ticket: _decodeTicket(row['payload_json'] as String),
        occurredAt: DateTime.parse(row['occurred_at'] as String).toUtc(),
        cursorPosition: row['cursor_position'] as int,
      )).toList(growable: false);
      final next = events.isEmpty
          ? cursor
          : KitchenTicketSyncCursor(
              trustedScopeId: trustedScopeId,
              position: events.last.cursorPosition!,
            );
      return KitchenTicketSyncReplayPage(
        events: events,
        nextCursor: next,
        hasMore: next.position < highWater,
        cursorExpired: false,
      );
    });
  }

  /// Retains events from [firstRetainedPosition] onward. Cursors below the
  /// preceding position become explicitly expired and require a fresh snapshot.
  /// The host owns the retention window and must advertise it to clients.
  Future<int> pruneSyncEventsBefore({
    required String trustedScopeId,
    required int firstRetainedPosition,
  }) async {
    _requireStable(trustedScopeId, 'trustedScopeId');
    if (firstRetainedPosition < 1) {
      throw ArgumentError.value(firstRetainedPosition, 'firstRetainedPosition');
    }
    _assertOpen();
    return _transaction(() {
      final rows = _database.select(
        'SELECT next_position, first_retained_position FROM kitchen_sync_scope_cursor WHERE scope_id = ?',
        [trustedScopeId],
      );
      if (rows.isEmpty) {
        if (firstRetainedPosition != 1) {
          throw ArgumentError('Cannot advance retention beyond an empty stream.');
        }
        return 0;
      }
      final highWater = (rows.single['next_position'] as int) - 1;
      final previousFloor = rows.single['first_retained_position'] as int;
      if (firstRetainedPosition < previousFloor ||
          firstRetainedPosition > highWater + 1) {
        throw ArgumentError('Retention floor must advance within the committed stream.');
      }
      _database.execute(
        'DELETE FROM kitchen_ticket_sync_event WHERE scope_id = ? AND cursor_position < ?',
        [trustedScopeId, firstRetainedPosition],
      );
      final deleted = _database.updatedRows;
      _database.execute(
        'UPDATE kitchen_sync_scope_cursor SET first_retained_position = ? WHERE scope_id = ?',
        [firstRetainedPosition, trustedScopeId],
      );
      return deleted;
    });
  }

  void _appendSyncEvent(
    String trustedScopeId,
    KitchenTicket ticket,
    DateTime occurredAt,
  ) {
    _database.execute(
      '''
      INSERT INTO kitchen_sync_scope_cursor
        (scope_id, next_position, first_retained_position)
      VALUES (?, 1, 1)
      ON CONFLICT(scope_id) DO NOTHING
      ''',
      [trustedScopeId],
    );
    final rows = _database.select(
      'SELECT next_position FROM kitchen_sync_scope_cursor WHERE scope_id = ?',
      [trustedScopeId],
    );
    final position = rows.single['next_position'] as int;
    _database.execute(
      'UPDATE kitchen_sync_scope_cursor SET next_position = ? WHERE scope_id = ?',
      [position + 1, trustedScopeId],
    );
    _database.execute(
      '''
      INSERT INTO kitchen_ticket_sync_event
        (scope_id, cursor_position, event_id, ticket_id, occurred_at, payload_json)
      VALUES (?, ?, ?, ?, ?, ?)
      ''',
      [
        trustedScopeId,
        position,
        _newToken(),
        ticket.id,
        occurredAt.toUtc().toIso8601String(),
        _encodeTicket(ticket),
      ],
    );
  }

  void close() {
    if (_closed) return;
    _database.dispose();
    _closed = true;
  }

  void _assertOpen() {
    if (_closed) throw StateError('Kitchen dispatch SQLite store is closed.');
  }

  T _transaction<T>(T Function() operation) {
    _assertOpen();
    _database.execute('BEGIN IMMEDIATE');
    try {
      final result = operation();
      _database.execute('COMMIT');
      return result;
    } catch (_) {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  KitchenOrderDispatchOutboxEvent _eventFromRow(dynamic row) {
    return KitchenOrderDispatchOutboxEvent(
      eventId: row['event_id'] as String,
      scopeId: row['scope_id'] as String,
      idempotencyKey: row['idempotency_key'] as String,
      orderId: row['order_id'] as String,
      orderRevision: row['order_revision'] as int,
      ticketIds: _decodeStringList(row['ticket_ids_json'] as String),
      occurredAt: DateTime.parse(row['occurred_at'] as String).toUtc(),
    );
  }

  static List<String> _decodeStringList(String value) =>
      (jsonDecode(value) as List).cast<String>();

  static String _encodeTicket(KitchenTicket ticket) =>
      jsonEncode(_ticketToJson(ticket));

  static KitchenTicket _decodeTicket(String value) =>
      _ticketFromJson(jsonDecode(value) as Map<String, dynamic>);

  static Map<String, Object?> _ticketToJson(KitchenTicket ticket) => {
        'id': ticket.id,
        'orderId': ticket.orderId,
        'sourceOrderRevision': ticket.sourceOrderRevision,
        'stateVersion': ticket.stateVersion,
        'stationId': ticket.stationId,
        'stationName': ticket.stationName,
        'customerLabel': ticket.customerLabel,
        'dueAt': ticket.dueAt.toUtc().toIso8601String(),
        'stage': ticket.stage.name,
        'notes': ticket.notes,
        'items': ticket.items.map((item) => {
          'menuItemId': item.menuItemId,
          'name': item.name,
          'quantity': item.quantity,
          'modifiers': item.modifiers,
          'sourceOrderLineId': item.sourceOrderLineId,
          'sourceProductId': item.sourceProductId,
          'dietaryTags': item.dietaryTags.map((tag) => tag.name).toList(),
          'notes': item.notes,
        }).toList(),
        'serviceContext': ticket.serviceContext == null
            ? null
            : _serviceContextToJson(ticket.serviceContext!),
      };

  static Map<String, Object?> _serviceContextToJson(FnbServiceContext value) => {
        'guestName': value.guestName,
        'partySize': value.partySize,
        'reservationTime': value.reservationTime?.toUtc().toIso8601String(),
        'vip': value.vip,
        'occasion': value.occasion,
        'notes': value.notes,
        'alerts': value.alerts.map((alert) => {
          'type': alert.type.name,
          'label': alert.label,
          'description': alert.description,
          'critical': alert.critical,
        }).toList(),
      };

  static KitchenTicket _ticketFromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List).map((raw) {
      final item = raw as Map<String, dynamic>;
      return KitchenTicketItem(
        menuItemId: item['menuItemId'] as String,
        name: item['name'] as String,
        quantity: item['quantity'] as int,
        modifiers: (item['modifiers'] as List).cast<String>(),
        sourceOrderLineId: item['sourceOrderLineId'] as String?,
        sourceProductId: item['sourceProductId'] as String?,
        dietaryTags: (item['dietaryTags'] as List)
            .map((tag) => FnbDietaryTag.values.byName(tag as String))
            .toList(growable: false),
        notes: item['notes'] as String?,
      );
    }).toList(growable: false);
    final rawContext = json['serviceContext'] as Map<String, dynamic>?;
    final context = rawContext == null ? null : FnbServiceContext(
      guestName: rawContext['guestName'] as String?,
      partySize: rawContext['partySize'] as int?,
      reservationTime: rawContext['reservationTime'] == null
          ? null
          : DateTime.parse(rawContext['reservationTime'] as String),
      vip: rawContext['vip'] as bool? ?? false,
      occasion: rawContext['occasion'] as String?,
      notes: rawContext['notes'] as String?,
      alerts: ((rawContext['alerts'] as List?) ?? const []).map((raw) {
        final alert = raw as Map<String, dynamic>;
        return FnbServiceAlert(
          type: FnbServiceAlertType.values.byName(alert['type'] as String),
          label: alert['label'] as String,
          description: alert['description'] as String?,
          critical: alert['critical'] as bool? ?? false,
        );
      }).toList(growable: false),
    );
    return KitchenTicket(
      id: json['id'] as String,
      orderId: json['orderId'] as String,
      sourceOrderRevision: json['sourceOrderRevision'] as int?,
      stateVersion: json['stateVersion'] as int? ?? 0,
      stationId: json['stationId'] as String,
      stationName: json['stationName'] as String,
      customerLabel: json['customerLabel'] as String,
      dueAt: DateTime.parse(json['dueAt'] as String),
      stage: KitchenTicketStage.values.byName(json['stage'] as String),
      notes: json['notes'] as String?,
      serviceContext: context,
      items: items,
    );
  }

  static void _requireStable(String value, String field) {
    if (value.trim().isEmpty || value != value.trim()) {
      throw ArgumentError.value(value, field, 'Must be a stable non-empty value.');
    }
  }

  static String _newToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
