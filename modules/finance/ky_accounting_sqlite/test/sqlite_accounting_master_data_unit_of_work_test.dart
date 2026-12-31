import 'dart:io';

import 'package:alhambra_accounting/alhambra_accounting.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';
import 'package:ky_accounting_sqlite/ky_accounting_sqlite.dart';

void main() {
  group('SqliteAccountingMasterDataUnitOfWork', () {
    late sqlite.Database db;
    late SqliteAccountingMasterDataUnitOfWork uow;
    setUp(() {
      db = sqlite.sqlite3.openInMemory();
      uow = SqliteAccountingMasterDataUnitOfWork.fromDatabase(db, scope: _scope());
    });
    tearDown(() async {
      await uow.close();
      db.dispose();
    });

    test('persists scoped accounts and canonical code lookup', () async {
      final account = _account();
      await uow.runInTransaction((tx) async {
        expect((await tx.createAccount(account)).revision, 1);
        expect((await tx.findAccountByCode(' cash-100 '))?.value.id, account.id);
        expect((await tx.listAccounts()).single.value.name, 'Cash');
      });
      final other = SqliteAccountingMasterDataUnitOfWork.fromDatabase(db,
        scope: AccountingPersistenceScope(tenantId:'tenant-b',legalEntityId:'entity-a',companyId:'company-a'));
      try {
        expect(await other.runInTransaction((tx)=>tx.findAccountById(account.id)), isNull);
      } finally { await other.close(); }
    });

    test('enforces optimistic account revisions and unique codes', () async {
      await uow.runInTransaction((tx) async {
        await tx.createAccount(_account());
        expect((await tx.replaceAccount(account:_account(name:'Cash and equivalents'),expectedRevision:1)).revision,2);
        await expectLater(tx.replaceAccount(account:_account(name:'Stale'),expectedRevision:1),throwsA(isA<StateError>()));
        await expectLater(tx.createAccount(_account(id:'duplicate-code',code:'cash-100')),throwsA(anything));
      });
    });

    test('enforces parent existence and rejects hierarchy cycles', () async {
      await uow.runInTransaction((tx) async {
        await expectLater(tx.createAccount(_account(id:'child',parentId:'missing')),throwsA(isA<StateError>()));
        await tx.createAccount(_account(id:'parent'));
        await tx.createAccount(_account(id:'child',code:'CASH-101',parentId:'parent'));
        await expectLater(tx.replaceAccount(account:_account(id:'parent',parentId:'child'),expectedRevision:1),throwsA(isA<StateError>()));
      });
    });

    test('enforces inclusive period overlap and optimistic revisions', () async {
      await uow.runInTransaction((tx) async {
        final first=_period('FY26',DateTime(2026,1,1),DateTime(2026,12,31));
        expect((await tx.createFinancialPeriod(first)).revision,1);
        await expectLater(tx.createFinancialPeriod(_period('FY26-Q4',DateTime(2026,10,1),DateTime(2027,1,1))),throwsA(anything));
        final changed=_period('FY26',DateTime(2026,1,1),DateTime(2026,11,30));
        expect((await tx.replaceFinancialPeriod(period:changed,expectedRevision:1)).revision,2);
        await expectLater(tx.replaceFinancialPeriod(period:first,expectedRevision:1),throwsA(isA<StateError>()));
        expect((await tx.findPostingPeriod(DateTime(2026,6,1)))?.value.key,'FY26');
      });
    });

    test('closed periods are not posting targets; reopened periods are eligible', () async {
      await uow.runInTransaction((tx) async {
        final closed = FinancialPeriod(
          key: 'FY29', label: 'FY29', startsOn: DateTime(2029, 1, 1),
          endsOn: DateTime(2029, 12, 31), status: FinancialPeriodStatus.closed,
        );
        await tx.createFinancialPeriod(closed);
        expect(await tx.findFinancialPeriod('FY29'), isNotNull);
        expect(await tx.findPostingPeriod(DateTime(2029, 6, 1)), isNull);

        final reopened = FinancialPeriod(
          key: 'FY30', label: 'FY30', startsOn: DateTime(2030, 1, 1),
          endsOn: DateTime(2030, 12, 31), status: FinancialPeriodStatus.reopened,
        );
        await tx.createFinancialPeriod(reopened);
        expect((await tx.findPostingPeriod(DateTime(2030, 6, 1)))?.value.status,
            FinancialPeriodStatus.reopened);
      });
    });

    test('period, immutable audit and outbox commit or roll back together', () async {
      final period=_period('FY27',DateTime(2027,1,1),DateTime(2027,12,31));
      await expectLater(uow.runInTransaction((tx) async {
        await tx.createFinancialPeriod(period);
        await tx.appendFinancialPeriodAudit(_audit('audit-rollback','FY27'));
        await tx.appendOutboxMessage(_outbox('outbox-rollback','FY27'));
        throw StateError('force rollback');
      }),throwsA(isA<StateError>()));
      expect(await uow.runInTransaction((tx)=>tx.findFinancialPeriod('FY27')),isNull);
      expect(await uow.runInTransaction((tx)=>tx.listFinancialPeriodAudit()),isEmpty);
      expect(db.select('SELECT COUNT(*) AS c FROM accounting_master_outbox').single['c'],0);

      await uow.runInTransaction((tx) async {
        await tx.createFinancialPeriod(period);
        await tx.appendFinancialPeriodAudit(_audit('audit-commit','FY27'));
        await tx.appendOutboxMessage(_outbox('outbox-commit','FY27'));
        expect((await tx.listFinancialPeriodAudit(periodKey:'FY27')).single.id,'audit-commit');
      });
      expect(db.select('SELECT COUNT(*) AS c FROM accounting_master_outbox').single['c'],1);
      expect(()=>db.execute("UPDATE accounting_master_period_audit SET actor_id='changed'"),throwsA(anything));
      expect(()=>db.execute('DELETE FROM accounting_master_period_audit'),throwsA(anything));
    });

    test('combined exact-posting operations reject a foreign trusted scope', () async {
      final foreign = PostingSourceIdentity(
        tenantId: 'tenant-b', companyId: 'company-a', sourceSystem: 'billing',
        sourceType: 'invoice', sourceId: 'invoice-1', eventVersion: 1,
      );
      await expectLater(
        uow.runInTransaction((tx) => tx.findExactPostingBySource(foreign)),
        throwsA(isA<StateError>()),
      );
    });

    test('transaction handle is invalid after callback completes', () async {
      late AccountingMasterDataTransaction escaped;
      await uow.runInTransaction((tx) async { escaped=tx; });
      await expectLater(escaped.listAccounts(),throwsA(isA<StateError>()));
    });
  });

  test('master data survives close and reopen', () async {
    final directory=await Directory.systemTemp.createTemp('accounting-master-data-');
    final path=directory.path + '/master.sqlite';
    final first=SqliteAccountingMasterDataUnitOfWork.open(path,scope:_scope());
    await first.runInTransaction((tx) async {
      await tx.createAccount(_account());
      await tx.createFinancialPeriod(_period('FY28',DateTime(2028,1,1),DateTime(2028,12,31)));
    });
    await first.close();
    final reopened=SqliteAccountingMasterDataUnitOfWork.open(path,scope:_scope());
    try {
      final result=await reopened.runInTransaction((tx) async => [
        await tx.findAccountById('cash'), await tx.findFinancialPeriod('FY28'),
      ]);
      expect((result[0] as AccountingMasterDataVersion<AccountingAccount>?)?.value.code,'CASH-100');
      expect((result[1] as AccountingMasterDataVersion<FinancialPeriod>?)?.revision,1);
    } finally {
      await reopened.close();
      await directory.delete(recursive:true);
    }
  });
}

AccountingPersistenceScope _scope()=>AccountingPersistenceScope(
 tenantId:'tenant-a',legalEntityId:'entity-a',companyId:'company-a');
AccountingAccount _account({String id='cash',String code='CASH-100',String name='Cash',String? parentId})=>
 AccountingAccount(id:id,code:code,name:name,type:AccountingAccountType.asset,parentId:parentId,currencyCode:'IDR');
FinancialPeriod _period(String key,DateTime start,DateTime end)=>
 FinancialPeriod(key:key,label:key,startsOn:start,endsOn:end);
FinancialPeriodAuditEvent _audit(String id,String key)=>FinancialPeriodAuditEvent(
 id:id,periodKey:key,action:FinancialPeriodAuditAction.closed,
 occurredAt:DateTime.utc(2026,12,31),actorId:'test-actor',idempotencyKey:'idem-$id');
AccountingMasterDataOutboxMessage _outbox(String id,String aggregate)=>AccountingMasterDataOutboxMessage(
 id:id,aggregateType:'financial-period',aggregateId:aggregate,eventType:'accounting.period.created',
 occurredAt:DateTime.utc(2026,12,31),idempotencyKey:'idem-$id',payload:{'periodKey':aggregate});
