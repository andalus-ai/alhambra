import 'dart:io';

import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';
import 'package:alhambra_finance_cash_sqlite/alhambra_finance_cash_sqlite.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  late Sqlite3Database database;
  late CashSqliteUnitOfWork unitOfWork;
  final scope = CashScope(tenantId: 'tenant-a', legalEntityId: 'entity-a');
  final idr = CurrencyCode('IDR');

  Money money(int units) => Money.fromMajorUnits(
    currency: idr,
    units: BigInt.from(units),
  );

  CashAccount account(String id, {String code = 'DRAWER'}) => CashAccount(
    accountId: id,
    scope: scope,
    code: code,
    name: id,
    currency: idr,
    kind: CashAccountKind.physicalDrawer,
    createdAt: DateTime.utc(2026, 1, 1),
    revision: 1,
  );

  CashMovement receipt({
    String id = 'movement-1',
    String key = 'receipt:source-1:v1',
    int amount = 100,
    String target = 'drawer-1',
    String reason = 'Settlement evidence',
  }) => CashMovement(
    movementId: id,
    scope: scope,
    kind: CashMovementKind.receipt,
    amount: money(amount),
    toAccountId: target,
    source: CashSourceReference(
      system: 'settlement',
      type: 'cash-receipt',
      id: id,
      version: 1,
    ),
    idempotencyKey: key,
    actorId: 'operator-1',
    reason: reason,
    occurredAt: DateTime.utc(2026, 1, 2),
    recordedAt: DateTime.utc(2026, 1, 2, 0, 1),
  );

  setUp(() async {
    database = Sqlite3Database.memory();
    await database.open();
    await const CashSqliteMigrator().migrate(database);
    unitOfWork = CashSqliteUnitOfWork(database);
    await unitOfWork.runInTransaction(
      (tx) => tx.createAccount(
        account('drawer-1'),
        actorId: 'admin-1',
        reason: 'Initial setup',
        occurredAt: DateTime.utc(2026, 1, 1),
      ),
    );
  });

  tearDown(() async => database.close());

  test('persists account, movement, exact balance, audit, idempotency and outbox atomically', () async {
    final first = await unitOfWork.runInTransaction((tx) async {
      final balance = await tx.getBalance(scope, 'drawer-1');
      return tx.appendMovement(
        receipt(),
        expectedAccountRevisions: {'drawer-1': balance!.accountRevision},
      );
    });
    expect(first.disposition, CashAppendDisposition.inserted);

    final second = await unitOfWork.runInTransaction((tx) async {
      final balance = await tx.getBalance(scope, 'drawer-1');
      return tx.appendMovement(
        receipt(),
        expectedAccountRevisions: {'drawer-1': balance!.accountRevision},
      );
    });
    expect(second.disposition, CashAppendDisposition.replayed);

    final balance = await unitOfWork.runInTransaction(
      (tx) => tx.getBalance(scope, 'drawer-1'),
    );
    expect(balance!.balance, money(100));
    expect(balance.accountRevision, 2);

    expect(await _count('finance_cash_movements'), 1);
    expect(await _count('finance_cash_entries'), 1);
    expect(await _count('finance_cash_idempotency'), 1);
    expect(await _count('finance_cash_audit'), 2); // account creation + movement
    expect(await _count('finance_cash_outbox'), 2);
  });

  test('opening balance is immutable and accepted only once', () async {
    CashMovement opening(String id) => CashMovement(
      movementId: id,
      scope: scope,
      kind: CashMovementKind.openingBalance,
      amount: money(100),
      toAccountId: 'drawer-1',
      source: CashSourceReference(
        system: 'migration',
        type: 'opening-balance',
        id: id,
        version: 1,
      ),
      idempotencyKey: 'opening:$id',
      actorId: 'admin-1',
      reason: 'Opening migration balance',
      occurredAt: DateTime.utc(2026, 1, 1),
      recordedAt: DateTime.utc(2026, 1, 1),
    );

    await _append(opening('opening-1'));
    await expectLater(
      _append(opening('opening-2')),
      throwsA(isA<CashPersistenceConflict>()),
    );
    expect((await _balance('drawer-1')).balance, money(100));
    expect(await _count('finance_cash_movements'), 1);
  });

  test('source identity cannot be applied twice under different idempotency keys', () async {
    await _append(receipt());
    final duplicate = CashMovement(
      movementId: 'movement-2',
      scope: scope,
      kind: CashMovementKind.receipt,
      amount: money(100),
      toAccountId: 'drawer-1',
      source: CashSourceReference(
        system: 'settlement',
        type: 'cash-receipt',
        id: 'movement-1',
        version: 1,
      ),
      idempotencyKey: 'a-new-key',
      actorId: 'operator-1',
      reason: 'Duplicate settlement',
      occurredAt: DateTime.utc(2026, 1, 2),
      recordedAt: DateTime.utc(2026, 1, 2, 0, 1),
    );
    await expectLater(
      _append(duplicate),
      throwsA(isA<CashPersistenceConflict>()),
    );
    expect(await _count('finance_cash_movements'), 1);
  });

  test('committed balance survives database close and reopen', () async {
    final directory = await Directory.systemTemp.createTemp('cash-sqlite-restart-');
    var persistent = Sqlite3Database('${directory.path}/cash.db');
    addTearDown(() async {
      if (persistent.isOpen) await persistent.close();
      await directory.delete(recursive: true);
    });
    await persistent.open();
    await const CashSqliteMigrator().migrate(persistent);
    final durable = CashSqliteUnitOfWork(persistent);
    await durable.runInTransaction(
      (tx) => tx.createAccount(
        account('durable-drawer', code: 'DURABLE'),
        actorId: 'admin-1',
        reason: 'Durability test',
        occurredAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await durable.runInTransaction((tx) async {
      final snapshot = await tx.getBalance(scope, 'durable-drawer');
      await tx.appendMovement(
        receipt(
          id: 'durable-receipt',
          key: 'durable:receipt:v1',
          target: 'durable-drawer',
          amount: 321,
        ),
        expectedAccountRevisions: {
          'durable-drawer': snapshot!.accountRevision,
        },
      );
    });
    await persistent.close();

    persistent = Sqlite3Database('${directory.path}/cash.db');
    await persistent.open();
    await const CashSqliteMigrator().migrate(persistent);
    final reopened = CashSqliteUnitOfWork(persistent);
    final snapshot = await reopened.runInTransaction(
      (tx) => tx.getBalance(scope, 'durable-drawer'),
    );
    expect(snapshot!.balance, money(321));
    expect(snapshot.accountRevision, 2);
  });

  test('same idempotency key with changed payload conflicts', () async {
    await _append(receipt());
    await expectLater(
      _append(receipt(reason: 'different canonical payload')),
      throwsA(isA<CashPersistenceConflict>()),
    );
    expect(await _count('finance_cash_movements'), 1);
  });

  test('stale account revision rejects a competing movement', () async {
    final stale = await unitOfWork.runInTransaction(
      (tx) => tx.getBalance(scope, 'drawer-1'),
    );
    await unitOfWork.runInTransaction(
      (tx) => tx.appendMovement(
        receipt(),
        expectedAccountRevisions: {'drawer-1': stale!.accountRevision},
      ),
    );
    await expectLater(
      unitOfWork.runInTransaction(
        (tx) => tx.appendMovement(
          receipt(id: 'movement-2', key: 'receipt:source-2:v1'),
          expectedAccountRevisions: {'drawer-1': stale!.accountRevision},
        ),
      ),
      throwsA(isA<CashPersistenceConflict>()),
    );
    expect(await _count('finance_cash_movements'), 1);
  });

  test('concurrent writers using one revision commit at most once', () async {
    Future<bool> attempt(String id) async {
      try {
        await unitOfWork.runInTransaction((tx) => tx.appendMovement(
          receipt(id: id, key: 'concurrent:$id'),
          expectedAccountRevisions: {'drawer-1': 1},
        ));
        return true;
      } on CashPersistenceConflict {
        return false;
      }
    }

    final results = await Future.wait([
      attempt('concurrent-1'),
      attempt('concurrent-2'),
    ]);
    expect(results.where((result) => result), hasLength(1));
    expect(results.where((result) => !result), hasLength(1));
    expect(await _count('finance_cash_movements'), 1);
    expect((await _balance('drawer-1')).accountRevision, 2);
  });

  test('transfer updates both account balances and revisions atomically', () async {
    await unitOfWork.runInTransaction(
      (tx) => tx.createAccount(
        account('safe-1', code: 'SAFE'),
        actorId: 'admin-1',
        reason: 'Safe setup',
        occurredAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await _append(receipt(amount: 250));
    await unitOfWork.runInTransaction((tx) async {
      final drawer = await tx.getBalance(scope, 'drawer-1');
      final safe = await tx.getBalance(scope, 'safe-1');
      await tx.appendMovement(
        CashMovement(
          movementId: 'transfer-1',
          scope: scope,
          kind: CashMovementKind.transfer,
          amount: money(75),
          fromAccountId: 'drawer-1',
          toAccountId: 'safe-1',
          source: CashSourceReference(
            system: 'cash-office',
            type: 'transfer',
            id: 'transfer-1',
            version: 1,
          ),
          idempotencyKey: 'transfer:1',
          actorId: 'operator-1',
          reason: 'Move to safe',
          occurredAt: DateTime.utc(2026, 1, 3),
          recordedAt: DateTime.utc(2026, 1, 3),
        ),
        expectedAccountRevisions: {
          'drawer-1': drawer!.accountRevision,
          'safe-1': safe!.accountRevision,
        },
      );
    });
    final drawer = await _balance('drawer-1');
    final safe = await _balance('safe-1');
    expect(drawer.balance, money(175));
    expect(safe.balance, money(75));
    expect(drawer.accountRevision, 3);
    expect(safe.accountRevision, 2);
  });

  test('failed outbox insert rolls back movement, entries, revision and audit', () async {
    await database.execute('''
      CREATE TRIGGER reject_cash_outbox
      BEFORE INSERT ON finance_cash_outbox
      WHEN NEW.event_type = 'finance.cash.movement.appended'
      BEGIN
        SELECT RAISE(ABORT, 'injected outbox failure');
      END
    ''');
    await expectLater(_append(receipt()), throwsA(isA<Object>()));
    expect(await _count('finance_cash_movements'), 0);
    expect(await _count('finance_cash_entries'), 0);
    expect(await _count('finance_cash_idempotency'), 0);
    expect(await _count('finance_cash_audit'), 1); // account creation only
    expect(await _count('finance_cash_outbox'), 1);
    final balance = await _balance('drawer-1');
    expect(balance.balance, money(0));
    expect(balance.accountRevision, 1);
  });

  test('count requires matching revision and expected balance', () async {
    await _append(receipt(amount: 500));
    await unitOfWork.runInTransaction((tx) => tx.appendCount(
      CashCount(
        countId: 'count-1',
        scope: scope,
        accountId: 'drawer-1',
        expectedBalance: money(500),
        countedBalance: money(480),
        accountRevision: 2,
        countedBy: 'operator-1',
        countedAt: DateTime.utc(2026, 1, 4),
        reason: 'End of shift count',
      ),
    ));
    expect(await _count('finance_cash_counts'), 1);
    expect(await _count('finance_cash_audit'), 4); // count + pending review
    expect(await _count('finance_cash_outbox'), 4);
    final review = await unitOfWork.runInTransaction(
      (tx) => tx.getCountReview(scope, 'count-1'),
    );
    expect(review!.status, CashCountReviewStatus.pending);
    expect(review.revision, 1);
    await unitOfWork.runInTransaction((tx) => tx.appendCountReviewDecision(
      CashCountReviewDecision(
        scope: scope,
        countId: 'count-1',
        expectedReviewRevision: 1,
        status: CashCountReviewStatus.approvedForAdjustment,
        actorId: 'supervisor-1',
        reason: 'Verified cash count and supporting evidence.',
        occurredAt: DateTime.utc(2026, 1, 4, 1),
      ),
    ));
    final approved = await unitOfWork.runInTransaction(
      (tx) => tx.getCountReview(scope, 'count-1'),
    );
    expect(approved!.status, CashCountReviewStatus.approvedForAdjustment);
    expect(approved.revision, 2);
    await expectLater(
      unitOfWork.runInTransaction((tx) => tx.appendCountReviewDecision(
        CashCountReviewDecision(
          scope: scope,
          countId: 'count-1',
          expectedReviewRevision: 1,
          status: CashCountReviewStatus.rejected,
          actorId: 'supervisor-2',
          reason: 'Conflicting late decision.',
          occurredAt: DateTime.utc(2026, 1, 4, 2),
        ),
      )),
      throwsA(isA<CashPersistenceConflict>()),
    );
  });


  test('approved count variance adjustment is exact and idempotent', () async {
    await _append(receipt(amount: 500));
    await unitOfWork.runInTransaction((tx) => tx.appendCount(
      CashCount(
        countId: 'count-adjustment-1',
        scope: scope,
        accountId: 'drawer-1',
        expectedBalance: money(500),
        countedBalance: money(480),
        accountRevision: 2,
        countedBy: 'operator-1',
        countedAt: DateTime.utc(2026, 1, 4),
        reason: 'End of shift count',
      ),
    ));
    await unitOfWork.runInTransaction((tx) => tx.appendCountReviewDecision(
      CashCountReviewDecision(
        scope: scope,
        countId: 'count-adjustment-1',
        expectedReviewRevision: 1,
        status: CashCountReviewStatus.approvedForAdjustment,
        actorId: 'supervisor-1',
        reason: 'Verified shortage.',
        occurredAt: DateTime.utc(2026, 1, 4, 1),
      ),
    ));

    final adjustment = CashMovement(
      movementId: 'cash-count-variance-adjustment:count-adjustment-1',
      scope: scope,
      kind: CashMovementKind.adjustment,
      amount: money(20),
      fromAccountId: 'drawer-1',
      adjustmentDirection: CashAdjustmentDirection.decrease,
      source: CashSourceReference(
        system: 'alhambra_finance_cash',
        type: 'count_variance_review',
        id: 'count-adjustment-1',
        version: 2,
      ),
      idempotencyKey: 'cash-count-variance-adjustment:count-adjustment-1',
      actorId: 'supervisor-2',
      reason: 'Apply approved physical count shortage.',
      occurredAt: DateTime.utc(2026, 1, 4, 2),
      recordedAt: DateTime.utc(2026, 1, 4, 2),
    );
    final first = await _append(adjustment);
    final replay = await _append(adjustment);
    expect(first.disposition, CashAppendDisposition.inserted);
    expect(replay.disposition, CashAppendDisposition.replayed);
    expect((await _balance('drawer-1')).balance, money(480));
    expect((await _balance('drawer-1')).accountRevision, 3);
    expect(await _count('finance_cash_movements'), 2);
    expect(await _count('finance_cash_entries'), 2);
  });

  test('physical cash drawer cannot be overdrawn', () async {
    await expectLater(
      unitOfWork.runInTransaction((tx) async {
        final snapshot = await tx.getBalance(scope, 'drawer-1');
        return tx.appendMovement(
          CashMovement(
            movementId: 'cash-out-1',
            scope: scope,
            kind: CashMovementKind.disbursement,
            amount: money(1),
            fromAccountId: 'drawer-1',
            source: CashSourceReference(
              system: 'cash-office',
              type: 'cash-disbursement',
              id: 'cash-out-1',
              version: 1,
            ),
            idempotencyKey: 'cash-out:1',
            actorId: 'operator-1',
            reason: 'Petty cash payout',
            occurredAt: DateTime.utc(2026, 1, 2),
            recordedAt: DateTime.utc(2026, 1, 2),
          ),
          expectedAccountRevisions: {'drawer-1': snapshot!.accountRevision},
        );
      }),
      throwsA(isA<CashPersistenceConflict>()),
    );
    expect(await _count('finance_cash_movements'), 0);
  });

  test('account lookup never crosses tenant/legal-entity scope', () async {
    final otherScope = CashScope(tenantId: 'tenant-b', legalEntityId: 'entity-b');
    final found = await unitOfWork.runInTransaction(
      (tx) => tx.getAccount(otherScope, 'drawer-1'),
    );
    expect(found, isNull);
    await unitOfWork.runInTransaction(
      (tx) => tx.createAccount(
        CashAccount(
          accountId: 'drawer-1',
          scope: otherScope,
          code: 'DRAWER',
          name: 'Other tenant drawer',
          currency: idr,
          kind: CashAccountKind.physicalDrawer,
          createdAt: DateTime.utc(2026, 1, 1),
          revision: 1,
        ),
        actorId: 'admin-b',
        reason: 'Tenant setup',
        occurredAt: DateTime.utc(2026, 1, 1),
      ),
    );
    expect(await _count('finance_cash_accounts'), 2);
  });

  test('account closure requires zero balance and is terminal', () async {
    await _append(receipt(amount: 20));
    await expectLater(
      unitOfWork.runInTransaction(
        (tx) => tx.changeAccountStatus(
          scope: scope,
          accountId: 'drawer-1',
          nextStatus: CashAccountStatus.closed,
          expectedRevision: 2,
          actorId: 'admin-1',
          reason: 'Close drawer',
          occurredAt: DateTime.utc(2026, 1, 5),
          closedAt: DateTime.utc(2026, 1, 5),
        ),
      ),
      throwsA(isA<CashPersistenceConflict>()),
    );
    final suspended = await unitOfWork.runInTransaction(
      (tx) => tx.changeAccountStatus(
        scope: scope,
        accountId: 'drawer-1',
        nextStatus: CashAccountStatus.suspended,
        expectedRevision: 2,
        actorId: 'admin-1',
        reason: 'Temporarily suspend',
        occurredAt: DateTime.utc(2026, 1, 5),
      ),
    );
    expect(suspended.status, CashAccountStatus.suspended);
    expect(suspended.revision, 3);
  });

  Future<CashAppendReceipt> _append(CashMovement movement) =>
      unitOfWork.runInTransaction((tx) async {
        final snapshot = await tx.getBalance(scope, 'drawer-1');
        return tx.appendMovement(
          movement,
          expectedAccountRevisions: {
            'drawer-1': snapshot!.accountRevision,
          },
        );
      });

  Future<CashAccountBalanceSnapshot> _balance(String id) async =>
      (await unitOfWork.runInTransaction(
        (tx) => tx.getBalance(scope, id),
      ))!;

  Future<int> _count(String table) async {
    final rows = await database.query('SELECT COUNT(*) AS total FROM $table');
    return rows.single['total'] as int;
  }
}
