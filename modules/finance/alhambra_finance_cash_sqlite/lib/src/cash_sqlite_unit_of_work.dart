import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';
import 'package:ky_money/ky_money.dart';

/// Durable SQLite implementation of the Finance Cash transaction ports.
///
/// The host supplies an already-open [Database]. Every mutation, including
/// account revision changes, movement entries, idempotency, audit and outbox,
/// is committed through one database transaction.
final class CashSqliteUnitOfWork implements CashUnitOfWork {
  const CashSqliteUnitOfWork(this._database);

  final Database _database;

  @override
  Future<T> runInTransaction<T>(
    Future<T> Function(CashTransaction transaction) action,
  ) => _database.transaction(
    (tx) => action(_CashSqliteTransaction(tx)),
  );
}

/// A durable conflict: stale revision, changed idempotency payload or invalid
/// account state. Callers must not retry with a new key without reconciliation.
final class CashPersistenceConflict implements Exception {
  const CashPersistenceConflict(this.code);

  final String code;

  @override
  String toString() => 'CashPersistenceConflict($code)';
}

final class _CashSqliteTransaction implements CashTransaction {
  const _CashSqliteTransaction(this._tx);

  final DatabaseTransaction _tx;

  @override
  Future<CashAccount?> getAccount(CashScope scope, String accountId) async {
    final rows = await _tx.query(
      '''
      SELECT * FROM finance_cash_accounts
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND account_id = :account
      ''',
      parameters: _scopeParams(scope)..['account'] = accountId,
    );
    if (rows.isEmpty) return null;
    if (rows.length != 1) throw StateError('Cash account identity is ambiguous.');
    return _decodeAccount(rows.single, scope);
  }

  @override
  Future<void> createAccount({
    required CashAccount account,
    required String actorId,
    required String reason,
    required DateTime occurredAt,
  }) async {
    _required(actorId, 'actorId');
    _required(reason, 'reason');
    if (account.revision != 1 || account.status != CashAccountStatus.active) {
      throw ArgumentError('New Cash accounts must be active at revision 1.');
    }
    await _tx.execute(
      '''
      INSERT INTO finance_cash_accounts(
        tenant_id, legal_entity_id, account_id, code, name, currency_code,
        kind_code, status_code, created_at_micros, closed_at_micros, revision
      ) VALUES (
        :tenant, :entity, :account, :code, :name, :currency,
        :kind, :status, :createdAt, NULL, 1
      )
      ''',
      parameters: {
        ..._scopeParams(account.scope),
        'account': account.accountId,
        'code': account.code,
        'name': account.name,
        'currency': account.currency.value,
        'kind': account.kind.name,
        'status': account.status.name,
        'createdAt': account.createdAt.microsecondsSinceEpoch,
      },
    );
    await _appendAudit(
      scope: account.scope,
      auditId: 'cash-account-created:${account.accountId}',
      aggregateId: account.accountId,
      action: 'cash.account.created',
      actorId: actorId,
      occurredAt: occurredAt,
      details: {'accountCode': account.code, 'kind': account.kind.name, 'reason': reason},
    );
    await _appendOutbox(
      scope: account.scope,
      eventId: 'cash-account-created:${account.accountId}',
      aggregateId: account.accountId,
      eventType: 'finance.cash.account.created',
      occurredAt: occurredAt,
      payload: {'accountId': account.accountId, 'revision': 1},
    );
  }

  @override
  Future<CashAccount> changeAccountStatus({
    required CashScope scope,
    required String accountId,
    required CashAccountStatus nextStatus,
    required int expectedRevision,
    required String actorId,
    required String reason,
    required DateTime occurredAt,
    DateTime? closedAt,
  }) async {
    _required(actorId, 'actorId');
    _required(reason, 'reason');
    final account = await getAccount(scope, accountId);
    if (account == null) throw CashPersistenceConflict('cash_account_not_found');
    if (account.revision != expectedRevision) {
      throw CashPersistenceConflict('cash_account_revision_conflict');
    }
    final allowed = switch (account.status) {
      CashAccountStatus.active => {
        CashAccountStatus.suspended,
        CashAccountStatus.closed,
      },
      CashAccountStatus.suspended => {
        CashAccountStatus.active,
        CashAccountStatus.closed,
      },
      CashAccountStatus.closed => <CashAccountStatus>{},
    };
    if (!allowed.contains(nextStatus)) {
      throw CashPersistenceConflict('cash_account_status_transition_invalid');
    }
    final timestamp = closedAt?.toUtc();
    if (nextStatus == CashAccountStatus.closed) {
      if (timestamp == null || timestamp.isBefore(account.createdAt)) {
        throw ArgumentError('Closing requires a valid closedAt timestamp.');
      }
      final balance = await getBalance(scope, accountId);
      if (balance == null || balance.balance.coefficient != BigInt.zero) {
        throw CashPersistenceConflict('cash_account_nonzero_balance');
      }
    } else if (timestamp != null) {
      throw ArgumentError('closedAt is valid only when closing an account.');
    }
    final next = CashAccount(
      accountId: account.accountId,
      scope: account.scope,
      code: account.code,
      name: account.name,
      currency: account.currency,
      kind: account.kind,
      status: nextStatus,
      createdAt: account.createdAt,
      closedAt: timestamp,
      revision: account.revision + 1,
    );
    await _tx.execute(
      '''
      UPDATE finance_cash_accounts
      SET status_code = :status, closed_at_micros = :closedAt,
          revision = :nextRevision
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND account_id = :account AND revision = :expectedRevision
      ''',
      parameters: {
        ..._scopeParams(scope),
        'account': accountId,
        'status': nextStatus.name,
        'closedAt': timestamp?.microsecondsSinceEpoch,
        'nextRevision': next.revision,
        'expectedRevision': expectedRevision,
      },
    );
    await _appendAudit(
      scope: scope,
      auditId: 'cash-account-status:${accountId}:${next.revision}',
      aggregateId: accountId,
      action: 'cash.account.status_changed',
      actorId: actorId,
      occurredAt: occurredAt,
      details: {'from': account.status.name, 'to': nextStatus.name, 'reason': reason},
    );
    await _appendOutbox(
      scope: scope,
      eventId: 'cash-account-status:${accountId}:${next.revision}',
      aggregateId: accountId,
      eventType: 'finance.cash.account.status_changed',
      occurredAt: occurredAt,
      payload: {'accountId': accountId, 'revision': next.revision, 'status': nextStatus.name},
    );
    return next;
  }

  @override
  Future<CashAccountBalanceSnapshot?> getBalance(
    CashScope scope,
    String accountId,
  ) async {
    final account = await getAccount(scope, accountId);
    if (account == null) return null;
    final rows = await _tx.query(
      '''
      SELECT signed_coefficient, amount_scale, currency_code
      FROM finance_cash_entries
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND account_id = :account
      ''',
      parameters: _scopeParams(scope)..['account'] = accountId,
    );
    var total = Money.zero(account.currency);
    for (final row in rows) {
      if (row['currency_code'] != account.currency.value) {
        throw StateError('Cash account contains a cross-currency ledger entry.');
      }
      total = total.add(Money(
        currency: account.currency,
        coefficient: _readBigInt(row['signed_coefficient'], 'signed_coefficient'),
        scale: _readInt(row['amount_scale'], 'amount_scale'),
      ));
    }
    return CashAccountBalanceSnapshot(
      accountId: accountId,
      balance: total,
      accountRevision: account.revision,
      asOf: DateTime.now().toUtc(),
    );
  }

  @override
  Future<CashAppendReceipt> appendMovement(
    CashMovement movement, {
    required Map<String, int> expectedAccountRevisions,
  }) async {
    final payload = jsonEncode(_movementJson(movement));
    final params = _scopeParams(movement.scope);
    final existing = await _tx.query(
      '''
      SELECT movement_id, payload_json FROM finance_cash_idempotency
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND idempotency_key = :key
      ''',
      parameters: params..['key'] = movement.idempotencyKey,
    );
    if (existing.isNotEmpty) {
      final row = existing.single;
      if (row['payload_json'] != payload ||
          row['movement_id'] != movement.movementId) {
        throw const CashPersistenceConflict('idempotency_payload_mismatch');
      }
      return CashAppendReceipt(
        movementId: movement.movementId,
        disposition: CashAppendDisposition.replayed,
      );
    }

    final sourceRows = await _tx.query(
      '''
      SELECT movement_id FROM finance_cash_movements
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND source_system = :sourceSystem AND source_type = :sourceType
        AND source_id = :sourceId AND source_version = :sourceVersion
      ''',
      parameters: {
        ..._scopeParams(movement.scope),
        'sourceSystem': movement.source.system,
        'sourceType': movement.source.type,
        'sourceId': movement.source.id,
        'sourceVersion': movement.source.version,
      },
    );
    if (sourceRows.isNotEmpty) {
      throw CashPersistenceConflict('cash_source_identity_already_applied');
    }

    final affected = movement.affectedAccountIds.toList()..sort();
    final supplied = expectedAccountRevisions.keys.toSet();
    if (supplied.length != affected.length ||
        !supplied.containsAll(affected)) {
      throw ArgumentError('Expected revisions must match affected accounts exactly.');
    }
    final accounts = <String, CashAccount>{};
    for (final accountId in affected) {
      final account = await getAccount(movement.scope, accountId);
      if (account == null) throw CashPersistenceConflict('cash_account_not_found');
      if (!account.canAcceptMovements) {
        throw CashPersistenceConflict('cash_account_not_active');
      }
      if (account.currency != movement.amount.currency) {
        throw CashPersistenceConflict('cash_currency_mismatch');
      }
      if (account.revision != expectedAccountRevisions[accountId]) {
        throw CashPersistenceConflict('cash_account_revision_conflict');
      }
      final balance = await getBalance(movement.scope, accountId);
      if (balance == null) throw CashPersistenceConflict('cash_account_not_found');
      final delta = Money(
        currency: movement.amount.currency,
        coefficient: movement.amount.coefficient *
            BigInt.from(_entrySign(movement, accountId)),
        scale: movement.amount.scale,
      );
      if (balance.balance.add(delta).coefficient.isNegative) {
        throw CashPersistenceConflict('cash_insufficient_balance');
      }
      accounts[accountId] = account;
    }
    if (movement.kind == CashMovementKind.openingBalance) {
      final balance = await getBalance(movement.scope, affected.single);
      final priorEntries = await _tx.query(
        '''
        SELECT COUNT(*) AS total FROM finance_cash_entries
        WHERE tenant_id = :tenant AND legal_entity_id = :entity
          AND account_id = :account
        ''',
        parameters: _scopeParams(movement.scope)..['account'] = affected.single,
      );
      if (balance == null ||
          balance.balance.coefficient != BigInt.zero ||
          _readInt(priorEntries.single['total'], 'total') != 0) {
        throw CashPersistenceConflict('cash_opening_balance_already_recorded');
      }
    }

    await _tx.execute(
      '''
      INSERT INTO finance_cash_movements(
        tenant_id, legal_entity_id, movement_id, idempotency_key, payload_json,
        source_system, source_type, source_id, source_version, kind_code,
        currency_code, amount_coefficient, amount_scale,
        occurred_at_micros, recorded_at_micros
      ) VALUES (
        :tenant, :entity, :movement, :idempotency, :payload,
        :sourceSystem, :sourceType, :sourceId, :sourceVersion, :kind,
        :currency, :coefficient, :scale, :occurredAt, :recordedAt
      )
      ''',
      parameters: {
        ..._scopeParams(movement.scope),
        'movement': movement.movementId,
        'idempotency': movement.idempotencyKey,
        'payload': payload,
        'sourceSystem': movement.source.system,
        'sourceType': movement.source.type,
        'sourceId': movement.source.id,
        'sourceVersion': movement.source.version,
        'kind': movement.kind.name,
        'currency': movement.amount.currency.value,
        'coefficient': movement.amount.coefficient.toString(),
        'scale': movement.amount.scale,
        'occurredAt': movement.occurredAt.microsecondsSinceEpoch,
        'recordedAt': movement.recordedAt.microsecondsSinceEpoch,
      },
    );
    for (final accountId in affected) {
      final sign = _entrySign(movement, accountId);
      await _tx.execute(
        '''
        INSERT INTO finance_cash_entries(
          tenant_id, legal_entity_id, movement_id, account_id,
          signed_coefficient, amount_scale, currency_code
        ) VALUES (:tenant, :entity, :movement, :account, :coefficient, :scale, :currency)
        ''',
        parameters: {
          ..._scopeParams(movement.scope),
          'movement': movement.movementId,
          'account': accountId,
          'coefficient': (movement.amount.coefficient * BigInt.from(sign)).toString(),
          'scale': movement.amount.scale,
          'currency': movement.amount.currency.value,
        },
      );
      final account = accounts[accountId]!;
      await _tx.execute(
        '''
        UPDATE finance_cash_accounts SET revision = :next
        WHERE tenant_id = :tenant AND legal_entity_id = :entity
          AND account_id = :account AND revision = :expected
        ''',
        parameters: {
          ..._scopeParams(movement.scope),
          'account': accountId,
          'next': account.revision + 1,
          'expected': account.revision,
        },
      );
    }
    await _tx.execute(
      '''
      INSERT INTO finance_cash_idempotency(
        tenant_id, legal_entity_id, idempotency_key, movement_id,
        payload_json, recorded_at_micros
      ) VALUES (:tenant, :entity, :key, :movement, :payload, :recordedAt)
      ''',
      parameters: {
        ..._scopeParams(movement.scope),
        'key': movement.idempotencyKey,
        'movement': movement.movementId,
        'payload': payload,
        'recordedAt': movement.recordedAt.microsecondsSinceEpoch,
      },
    );
    await _appendAudit(
      scope: movement.scope,
      auditId: 'cash-movement:${movement.movementId}',
      aggregateId: movement.movementId,
      action: 'finance.cash.movement.appended',
      actorId: movement.actorId,
      occurredAt: movement.recordedAt,
      details: _movementJson(movement),
    );
    await _appendOutbox(
      scope: movement.scope,
      eventId: 'cash-movement:${movement.movementId}',
      aggregateId: movement.movementId,
      eventType: 'finance.cash.movement.appended',
      occurredAt: movement.recordedAt,
      payload: {'eventSchemaVersion': 1, ..._movementJson(movement)},
    );
    return CashAppendReceipt(
      movementId: movement.movementId,
      disposition: CashAppendDisposition.inserted,
    );
  }


  @override
  Future<CashCountReviewSnapshot?> getCountReview(
    CashScope scope,
    String countId,
  ) async {
    final counts = await _tx.query(
      '''SELECT * FROM finance_cash_counts
         WHERE tenant_id = :tenant AND legal_entity_id = :entity
           AND count_id = :countId''',
      parameters: _scopeParams(scope)..['countId'] = countId,
    );
    if (counts.isEmpty) return null;
    final row = counts.single;
    final payload = jsonDecode(_readString(row['payload_json'], 'payload_json'));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Invalid Cash count payload.');
    }
    final expected = Money.fromJson(Map<String, Object?>.from(payload['expectedBalance'] as Map));
    final counted = Money.fromJson(Map<String, Object?>.from(payload['countedBalance'] as Map));
    final count = CashCount(
      countId: countId,
      scope: scope,
      accountId: _readString(row['account_id'], 'account_id'),
      expectedBalance: expected,
      countedBalance: counted,
      accountRevision: _readInt(row['account_revision'], 'account_revision'),
      countedBy: _readString(row['counted_by'], 'counted_by'),
      countedAt: DateTime.fromMicrosecondsSinceEpoch(
        _readInt(row['counted_at_micros'], 'counted_at_micros'),
        isUtc: true,
      ),
      reason: _readString(row['reason'], 'reason'),
    );
    if (count.variance.coefficient == BigInt.zero) return null;
    final reviews = await _tx.query(
      '''SELECT * FROM finance_cash_count_reviews
         WHERE tenant_id = :tenant AND legal_entity_id = :entity
           AND count_id = :countId
         ORDER BY revision DESC LIMIT 1''',
      parameters: _scopeParams(scope)..['countId'] = countId,
    );
    if (reviews.isEmpty) {
      throw StateError('Non-zero Cash count is missing its initial review event.');
    }
    final latest = reviews.single;
    return CashCountReviewSnapshot(
      count: count,
      status: CashCountReviewStatus.values.byName(
        _readString(latest['status_code'], 'status_code'),
      ),
      revision: _readInt(latest['revision'], 'revision'),
      lastReviewedBy: _readString(latest['actor_id'], 'actor_id'),
      lastReviewedAt: DateTime.fromMicrosecondsSinceEpoch(
        _readInt(latest['occurred_at_micros'], 'occurred_at_micros'),
        isUtc: true,
      ),
      dispositionReason: _readString(latest['reason'], 'reason'),
    );
  }

  @override
  Future<void> appendCountReviewDecision(
    CashCountReviewDecision decision,
  ) async {
    final current = await getCountReview(decision.scope, decision.countId);
    if (current == null) throw CashPersistenceConflict('cash_count_review_not_found');
    if (current.revision != decision.expectedReviewRevision ||
        current.status != CashCountReviewStatus.pending) {
      throw CashPersistenceConflict('cash_count_review_revision_conflict');
    }
    if (current.count.countedBy == decision.actorId) {
      throw CashPersistenceConflict('cash_count_reviewer_separation_of_duties');
    }
    final nextRevision = current.revision + 1;
    await _tx.execute(
      '''INSERT INTO finance_cash_count_reviews(
        tenant_id, legal_entity_id, count_id, revision, status_code,
        actor_id, reason, occurred_at_micros
      ) VALUES (:tenant, :entity, :countId, :revision, :status, :actor, :reason, :at)''',
      parameters: {
        ..._scopeParams(decision.scope),
        'countId': decision.countId,
        'revision': nextRevision,
        'status': decision.status.name,
        'actor': decision.actorId,
        'reason': decision.reason,
        'at': decision.occurredAt.microsecondsSinceEpoch,
      },
    );
    final action = decision.status == CashCountReviewStatus.approvedForAdjustment
        ? 'finance.cash.count.variance.approved_for_adjustment'
        : 'finance.cash.count.variance.rejected';
    final payload = {
      'countId': decision.countId,
      'status': decision.status.name,
      'revision': nextRevision,
      'actorId': decision.actorId,
      'reason': decision.reason,
    };
    await _appendAudit(
      scope: decision.scope,
      auditId: 'cash-count-review:${decision.countId}:$nextRevision',
      aggregateId: decision.countId,
      action: action,
      actorId: decision.actorId,
      occurredAt: decision.occurredAt,
      details: payload,
    );
    await _appendOutbox(
      scope: decision.scope,
      eventId: 'cash-count-review:${decision.countId}:$nextRevision',
      aggregateId: decision.countId,
      eventType: action,
      occurredAt: decision.occurredAt,
      payload: {'eventSchemaVersion': 1, ...payload},
    );
  }

  @override
  Future<void> appendCount(CashCount count) async {
    final account = await getAccount(count.scope, count.accountId);
    if (account == null) throw CashPersistenceConflict('cash_account_not_found');
    if (!account.canAcceptMovements ||
        (account.kind != CashAccountKind.physicalDrawer &&
            account.kind != CashAccountKind.pettyCashFund)) {
      throw CashPersistenceConflict('cash_account_not_countable');
    }
    if (account.revision != count.accountRevision) {
      throw CashPersistenceConflict('cash_count_revision_conflict');
    }
    if (account.currency != count.countedBalance.currency) {
      throw CashPersistenceConflict('cash_currency_mismatch');
    }
    final snapshot = await getBalance(count.scope, count.accountId);
    if (snapshot == null || snapshot.balance != count.expectedBalance) {
      throw CashPersistenceConflict('cash_count_expected_balance_mismatch');
    }
    final payload = {
      'schemaVersion': CashCount.schemaVersion,
      'countId': count.countId,
      'accountId': count.accountId,
      'expectedBalance': count.expectedBalance.toJson(),
      'countedBalance': count.countedBalance.toJson(),
      'variance': count.variance.toJson(),
      'accountRevision': count.accountRevision,
      'countedBy': count.countedBy,
      'countedAt': count.countedAt.toIso8601String(),
      'reason': count.reason,
    };
    await _tx.execute(
      '''
      INSERT INTO finance_cash_counts(
        tenant_id, legal_entity_id, count_id, account_id,
        expected_coefficient, expected_scale, counted_coefficient,
        counted_scale, currency_code, account_revision, counted_by,
        counted_at_micros, reason, payload_json
      ) VALUES (
        :tenant, :entity, :countId, :account, :expectedCoefficient,
        :expectedScale, :countedCoefficient, :countedScale, :currency,
        :revision, :countedBy, :countedAt, :reason, :payload
      )
      ''',
      parameters: {
        ..._scopeParams(count.scope),
        'countId': count.countId,
        'account': count.accountId,
        'expectedCoefficient': count.expectedBalance.coefficient.toString(),
        'expectedScale': count.expectedBalance.scale,
        'countedCoefficient': count.countedBalance.coefficient.toString(),
        'countedScale': count.countedBalance.scale,
        'currency': count.countedBalance.currency.value,
        'revision': count.accountRevision,
        'countedBy': count.countedBy,
        'countedAt': count.countedAt.microsecondsSinceEpoch,
        'reason': count.reason,
        'payload': jsonEncode(payload),
      },
    );
    if (count.variance.coefficient != BigInt.zero) {
      await _tx.execute(
        '''INSERT INTO finance_cash_count_reviews(
          tenant_id, legal_entity_id, count_id, revision, status_code,
          actor_id, reason, occurred_at_micros
        ) VALUES (:tenant, :entity, :countId, 1, 'pending', :actor, :reason, :at)''',
        parameters: {
          ..._scopeParams(count.scope),
          'countId': count.countId,
          'actor': count.countedBy,
          'reason': 'Awaiting independent variance review.',
          'at': count.countedAt.microsecondsSinceEpoch,
        },
      );
      await _appendAudit(
        scope: count.scope,
        auditId: 'cash-count-review:${count.countId}:1',
        aggregateId: count.countId,
        action: 'finance.cash.count.variance.review_requested',
        actorId: count.countedBy,
        occurredAt: count.countedAt,
        details: {'countId': count.countId, 'variance': count.variance.toJson()},
      );
      await _appendOutbox(
        scope: count.scope,
        eventId: 'cash-count-review:${count.countId}:1',
        aggregateId: count.countId,
        eventType: 'finance.cash.count.variance.review_requested',
        occurredAt: count.countedAt,
        payload: {'eventSchemaVersion': 1, 'countId': count.countId},
      );
    }
    await _appendAudit(
      scope: count.scope,
      auditId: 'cash-count:${count.countId}',
      aggregateId: count.countId,
      action: 'finance.cash.count.recorded',
      actorId: count.countedBy,
      occurredAt: count.countedAt,
      details: payload,
    );
    await _appendOutbox(
      scope: count.scope,
      eventId: 'cash-count:${count.countId}',
      aggregateId: count.countId,
      eventType: 'finance.cash.count.recorded',
      occurredAt: count.countedAt,
      payload: {'eventSchemaVersion': 1, ...payload},
    );
  }

  Future<void> _appendAudit({
    required CashScope scope,
    required String auditId,
    required String aggregateId,
    required String action,
    required String actorId,
    required DateTime occurredAt,
    required Map<String, Object?> details,
  }) => _tx.execute(
    '''
    INSERT INTO finance_cash_audit(
      tenant_id, legal_entity_id, audit_id, aggregate_id,
      action_code, actor_id, occurred_at_micros, details_json
    ) VALUES (:tenant, :entity, :audit, :aggregate, :action, :actor, :at, :details)
    ''',
    parameters: {
      ..._scopeParams(scope),
      'audit': auditId,
      'aggregate': aggregateId,
      'action': action,
      'actor': actorId,
      'at': occurredAt.toUtc().microsecondsSinceEpoch,
      'details': jsonEncode(details),
    },
  );

  Future<void> _appendOutbox({
    required CashScope scope,
    required String eventId,
    required String aggregateId,
    required String eventType,
    required DateTime occurredAt,
    required Map<String, Object?> payload,
  }) => _tx.execute(
    '''
    INSERT INTO finance_cash_outbox(
      tenant_id, legal_entity_id, event_id, aggregate_id,
      event_type, event_version, occurred_at_micros, payload_json
    ) VALUES (:tenant, :entity, :event, :aggregate, :type, 1, :at, :payload)
    ''',
    parameters: {
      ..._scopeParams(scope),
      'event': eventId,
      'aggregate': aggregateId,
      'type': eventType,
      'at': occurredAt.toUtc().microsecondsSinceEpoch,
      'payload': jsonEncode(payload),
    },
  );
}

int _entrySign(CashMovement movement, String accountId) {
  switch (movement.kind) {
    case CashMovementKind.openingBalance:
    case CashMovementKind.receipt:
      return 1;
    case CashMovementKind.disbursement:
      return -1;
    case CashMovementKind.transfer:
      return movement.toAccountId == accountId ? 1 : -1;
    case CashMovementKind.adjustment:
      return movement.adjustmentDirection == CashAdjustmentDirection.increase
          ? 1
          : -1;
  }
}

Map<String, Object?> _movementJson(CashMovement movement) => {
  'schemaVersion': CashMovement.schemaVersion,
  'movementId': movement.movementId,
  'scope': {
    'tenantId': movement.scope.tenantId,
    'legalEntityId': movement.scope.legalEntityId,
  },
  'kind': movement.kind.name,
  'amount': movement.amount.toJson(),
  'fromAccountId': movement.fromAccountId,
  'toAccountId': movement.toAccountId,
  'adjustmentDirection': movement.adjustmentDirection?.name,
  'source': {
    'system': movement.source.system,
    'type': movement.source.type,
    'id': movement.source.id,
    'version': movement.source.version,
  },
  'idempotencyKey': movement.idempotencyKey,
  'actorId': movement.actorId,
  'reason': movement.reason,
  'occurredAt': movement.occurredAt.toIso8601String(),
  'recordedAt': movement.recordedAt.toIso8601String(),
};

CashAccount _decodeAccount(Map<String, Object?> row, CashScope scope) {
  final kind = CashAccountKind.values.byName(_readString(row['kind_code'], 'kind_code'));
  final status = CashAccountStatus.values.byName(_readString(row['status_code'], 'status_code'));
  final closedMicros = row['closed_at_micros'];
  return CashAccount(
    accountId: _readString(row['account_id'], 'account_id'),
    scope: scope,
    code: _readString(row['code'], 'code'),
    name: _readString(row['name'], 'name'),
    currency: CurrencyCode(_readString(row['currency_code'], 'currency_code')),
    kind: kind,
    status: status,
    createdAt: DateTime.fromMicrosecondsSinceEpoch(
      _readInt(row['created_at_micros'], 'created_at_micros'),
      isUtc: true,
    ),
    closedAt: closedMicros == null
        ? null
        : DateTime.fromMicrosecondsSinceEpoch(
            _readInt(closedMicros, 'closed_at_micros'),
            isUtc: true,
          ),
    revision: _readInt(row['revision'], 'revision'),
  );
}

Map<String, Object?> _scopeParams(CashScope scope) => {
  'tenant': scope.tenantId,
  'entity': scope.legalEntityId,
};

String _readString(Object? value, String field) {
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Invalid Cash $field.', value);
}

int _readInt(Object? value, String field) {
  if (value is int && value >= 0) return value;
  throw FormatException('Invalid Cash $field.', value);
}

BigInt _readBigInt(Object? value, String field) {
  if (value is! String || !RegExp(r'^-?(0|[1-9]\d*)$').hasMatch(value)) {
    throw FormatException('Invalid Cash $field.', value);
  }
  return BigInt.parse(value);
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
