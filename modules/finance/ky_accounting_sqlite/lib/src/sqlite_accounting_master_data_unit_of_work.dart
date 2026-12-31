import 'dart:convert';
import 'dart:io';

import 'package:alhambra_accounting/alhambra_accounting.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'sqlite_exact_accounting_posting_unit_of_work.dart';

/// Scoped durable master-data adapter sharing the exact-ledger transaction engine.
final class SqliteAccountingMasterDataUnitOfWork implements AccountingMasterDataUnitOfWork {
  final sqlite.Database _db;
  final bool _ownsDb;
  final SqliteExactAccountingPostingUnitOfWork _exact;
  bool _closed = false;

  SqliteAccountingMasterDataUnitOfWork._(this._db, this._ownsDb, this.scope)
      : _exact = SqliteExactAccountingPostingUnitOfWork.fromDatabase(_db);

  factory SqliteAccountingMasterDataUnitOfWork.open(
    String path, {required AccountingPersistenceScope scope}
  ) {
    File(path).parent.createSync(recursive: true);
    final db = sqlite.sqlite3.open(path);
    try {
      return SqliteAccountingMasterDataUnitOfWork._(db, true, scope);
    } on Object {
      db.dispose();
      rethrow;
    }
  }

  factory SqliteAccountingMasterDataUnitOfWork.fromDatabase(
    sqlite.Database db, {required AccountingPersistenceScope scope}
  ) => SqliteAccountingMasterDataUnitOfWork._(db, false, scope);

  @override
  final AccountingPersistenceScope scope;

  void _ensureOpen() {
    if (_closed) throw StateError('Accounting master-data unit of work is closed.');
  }

  @override
  Future<T> runExactInTransaction<T>(
    Future<T> Function(ExactAccountingPostingTransaction transaction) action,
  ) {
    _ensureOpen();
    return _exact.runExactInTransaction((exact) async {
      final tx = _MasterTx(_db, scope, exact);
      try {
        return await action(tx);
      } finally {
        tx.invalidate();
      }
    });
  }

  @override
  Future<T> runInTransaction<T>(
    Future<T> Function(AccountingMasterDataTransaction transaction) action,
  ) {
    _ensureOpen();
    return _exact.runExactInTransaction((exact) async {
      final tx = _MasterTx(_db, scope, exact);
      try {
        return await action(tx);
      } finally {
        tx.invalidate();
      }
    });
  }

  Future<void> close() async {
    if (_closed) return;
    await _exact.close();
    _closed = true;
    if (_ownsDb) _db.dispose();
  }
}

final class _MasterTx implements AccountingMasterDataTransaction {
  final sqlite.Database db;
  final AccountingPersistenceScope scope;
  final ExactAccountingPostingTransaction exact;
  bool active = true;

  _MasterTx(this.db, this.scope, this.exact);
  void invalidate() => active = false;
  void check() {
    if (!active) throw StateError('Accounting transaction is no longer active.');
  }

  List<Object?> get args => [scope.tenantId, scope.legalEntityId, scope.companyId];

  void checkSource(PostingSourceIdentity source) {
    check();
    if (source.tenantId != scope.tenantId || source.companyId != scope.companyId) {
      throw StateError('Posting source is outside the trusted Accounting persistence scope.');
    }
  }

  @override
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source) {
    checkSource(source); return exact.findExactPostingBySource(source);
  }
  @override
  Future<PostingIdempotencyRecord?> findExactIdempotencyRecord(PostingSourceIdentity source) {
    checkSource(source); return exact.findExactIdempotencyRecord(source);
  }
  @override
  Future<void> insertExactPosting(PostingSourceIdentity source, ExactLedgerPosting posting) {
    checkSource(source); return exact.insertExactPosting(source, posting);
  }
  @override
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record) {
    checkSource(record.source); return exact.insertExactIdempotencyRecord(record);
  }
  @override
  Future<void> appendExactAuditRecord(AccountingPostingAuditRecord record) {
    checkSource(record.source); return exact.appendExactAuditRecord(record);
  }
  @override
  Future<void> appendExactOutboxMessage(AccountingPostingOutboxMessage message) {
    check();
    final rows = db.select('''SELECT tenant_id, company_id FROM exact_accounting_postings
      WHERE posting_id=?''', [message.aggregateId]);
    if (rows.isEmpty || rows.single['tenant_id'] != scope.tenantId ||
        rows.single['company_id'] != scope.companyId) {
      throw StateError('Exact outbox aggregate is outside the trusted Accounting persistence scope.');
    }
    return exact.appendExactOutboxMessage(message);
  }

  @override
  Future<AccountingMasterDataVersion<AccountingAccount>?> findPostingAccount(String id) async {
    final found = await findAccountById(id);
    return found != null && found.value.isActive && found.value.allowPosting ? found : null;
  }

  @override
  Future<AccountingMasterDataVersion<FinancialPeriod>?> findPostingPeriod(DateTime date) async {
    check();
    final day = _date(date);
    final rows = db.select('''SELECT * FROM accounting_master_periods
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=?
      AND starts_on<=? AND ends_on>=? ORDER BY period_key''', [...args, day, day]);
    if (rows.length > 1) throw StateError('Ambiguous financial-period coverage.');
    if (rows.isEmpty) return null;
    final period = _period(rows.single);
    // A closed period is retained for reporting/history but must not be
    // returned as a posting target. Reopened periods are eligible again.
    if (period.value.status == FinancialPeriodStatus.closed) return null;
    return period;
  }

  @override
  Future<AccountingMasterDataVersion<AccountingAccount>?> findAccountById(String id) async {
    check();
    final rows = db.select('''SELECT * FROM accounting_master_accounts
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=? AND account_id=?''', [...args, id]);
    return rows.isEmpty ? null : _account(rows.single);
  }

  @override
  Future<AccountingMasterDataVersion<AccountingAccount>?> findAccountByCode(String code) async {
    check();
    final rows = db.select('''SELECT * FROM accounting_master_accounts
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=? AND canonical_account_code=?''',
      [...args, _canonical(code)]);
    return rows.isEmpty ? null : _account(rows.single);
  }

  @override
  Future<List<AccountingMasterDataVersion<AccountingAccount>>> listAccounts() async {
    check();
    return db.select('''SELECT * FROM accounting_master_accounts
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=?
      ORDER BY canonical_account_code, account_id''', args).map(_account).toList(growable:false);
  }

  @override
  Future<AccountingMasterDataVersion<AccountingAccount>> createAccount(AccountingAccount account) async {
    check(); _validateAccount(account);
    db.execute('''INSERT INTO accounting_master_accounts(
      tenant_id,legal_entity_id,company_id,account_id,account_code,canonical_account_code,
      name,account_type,parent_id,is_active,allow_posting,report_section,cash_flow_category,
      tax_tag,currency_code,entity_id,branch_id,revision
    ) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,1)''', [...args, ..._accountValues(account)]);
    return AccountingMasterDataVersion(value:account, revision:1);
  }

  @override
  Future<AccountingMasterDataVersion<AccountingAccount>> replaceAccount({
    required AccountingAccount account, required int expectedRevision,
  }) async {
    check(); _validateAccount(account);
    if (expectedRevision < 1) throw ArgumentError.value(expectedRevision,'expectedRevision');
    db.execute('''UPDATE accounting_master_accounts SET
      account_code=?,canonical_account_code=?,name=?,account_type=?,parent_id=?,
      is_active=?,allow_posting=?,report_section=?,cash_flow_category=?,tax_tag=?,
      currency_code=?,entity_id=?,branch_id=?,revision=revision+1
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=? AND account_id=? AND revision=?''',
      [..._accountValues(account).skip(1), ...args, account.id, expectedRevision]);
    final changed = db.select('SELECT changes() AS changed').single['changed'] as int;
    if (changed == 0) throw StateError('Account revision conflict or account not found.');
    return AccountingMasterDataVersion(value:account, revision:expectedRevision+1);
  }

  void _validateAccount(AccountingAccount account) {
    if ([account.id,account.code,account.name,account.currencyCode].any((v)=>v.trim().isEmpty)) {
      throw ArgumentError('Account ID, code, name and currency are required.');
    }
    if (account.parentId == account.id) throw ArgumentError('Account cannot parent itself.');
    var parent = account.parentId;
    final visited = <String>{account.id};
    while (parent != null) {
      if (!visited.add(parent)) throw StateError('Chart-of-accounts parent cycle detected.');
      final rows = db.select('''SELECT parent_id FROM accounting_master_accounts
        WHERE tenant_id=? AND legal_entity_id=? AND company_id=? AND account_id=?''', [...args,parent]);
      if (rows.isEmpty) {
        if (parent == account.parentId) throw StateError('Parent account not found in this scope.');
        break;
      }
      parent = rows.single['parent_id'] as String?;
    }
  }

  @override
  Future<AccountingMasterDataVersion<FinancialPeriod>?> findFinancialPeriod(String key) async {
    check();
    final rows = db.select('''SELECT * FROM accounting_master_periods
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=? AND period_key=?''', [...args,key]);
    return rows.isEmpty ? null : _period(rows.single);
  }

  @override
  Future<List<AccountingMasterDataVersion<FinancialPeriod>>> listFinancialPeriods() async {
    check();
    return db.select('''SELECT * FROM accounting_master_periods
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=?
      ORDER BY starts_on,period_key''', args).map(_period).toList(growable:false);
  }

  @override
  Future<AccountingMasterDataVersion<FinancialPeriod>> createFinancialPeriod(FinancialPeriod period) async {
    check();
    db.execute('''INSERT INTO accounting_master_periods(
      tenant_id,legal_entity_id,company_id,period_key,label,starts_on,ends_on,status,revision
    ) VALUES (?,?,?,?,?,?,?,?,1)''', [...args,..._periodValues(period)]);
    return AccountingMasterDataVersion(value:period, revision:1);
  }

  @override
  Future<AccountingMasterDataVersion<FinancialPeriod>> replaceFinancialPeriod({
    required FinancialPeriod period, required int expectedRevision,
  }) async {
    check();
    if (expectedRevision < 1) throw ArgumentError.value(expectedRevision,'expectedRevision');
    db.execute('''UPDATE accounting_master_periods SET
      label=?,starts_on=?,ends_on=?,status=?,revision=revision+1
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=? AND period_key=? AND revision=?''',
      [period.label,_date(period.startsOn),_date(period.endsOn),period.status.name,
       ...args,period.key,expectedRevision]);
    final changed = db.select('SELECT changes() AS changed').single['changed'] as int;
    if (changed == 0) throw StateError('Financial-period revision conflict or period not found.');
    return AccountingMasterDataVersion(value:period, revision:expectedRevision+1);
  }

  @override
  Future<void> appendFinancialPeriodAudit(FinancialPeriodAuditEvent event) async {
    check();
    db.execute('''INSERT INTO accounting_master_period_audit(
      tenant_id,legal_entity_id,company_id,audit_id,period_key,action,occurred_at_micros,
      actor_id,idempotency_key,reason,report_package_hash,report_package_hash_algorithm,
      closing_entry_posting_id,closing_entry_reference,closing_entry_posted_at_micros
    ) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)''', [
      ...args,event.id,event.periodKey,event.action.name,
      event.occurredAt.toUtc().microsecondsSinceEpoch,event.actorId,event.idempotencyKey,
      event.reason,event.reportPackageHash,event.reportPackageHashAlgorithm,
      event.closingEntryPostingId,event.closingEntryReference,
      event.closingEntryPostedAt?.toUtc().microsecondsSinceEpoch,
    ]);
  }

  @override
  Future<List<FinancialPeriodAuditEvent>> listFinancialPeriodAudit({String? periodKey}) async {
    check();
    final rows = db.select('''SELECT * FROM accounting_master_period_audit
      WHERE tenant_id=? AND legal_entity_id=? AND company_id=?
      AND (? IS NULL OR period_key=?) ORDER BY occurred_at_micros,audit_id''',
      [...args,periodKey,periodKey]);
    return rows.map((r)=>FinancialPeriodAuditEvent(
      id:r['audit_id'] as String, periodKey:r['period_key'] as String,
      action:FinancialPeriodAuditAction.values.byName(r['action'] as String),
      occurredAt:DateTime.fromMicrosecondsSinceEpoch(r['occurred_at_micros'] as int,isUtc:true),
      actorId:r['actor_id'] as String,idempotencyKey:r['idempotency_key'] as String,
      reason:r['reason'] as String?,reportPackageHash:r['report_package_hash'] as String?,
      reportPackageHashAlgorithm:r['report_package_hash_algorithm'] as String?,
      closingEntryPostingId:r['closing_entry_posting_id'] as String?,
      closingEntryReference:r['closing_entry_reference'] as String?,
      closingEntryPostedAt:r['closing_entry_posted_at_micros']==null ? null :
        DateTime.fromMicrosecondsSinceEpoch(r['closing_entry_posted_at_micros'] as int,isUtc:true),
    )).toList(growable:false);
  }

  @override
  Future<void> appendOutboxMessage(AccountingMasterDataOutboxMessage message) async {
    check();
    db.execute('''INSERT INTO accounting_master_outbox(
      tenant_id,legal_entity_id,company_id,message_id,aggregate_type,aggregate_id,
      event_type,occurred_at_micros,idempotency_key,payload_json
    ) VALUES (?,?,?,?,?,?,?,?,?,?)''', [
      ...args,message.id,message.aggregateType,message.aggregateId,message.eventType,
      message.occurredAt.toUtc().microsecondsSinceEpoch,message.idempotencyKey,
      jsonEncode(message.payload),
    ]);
  }

  AccountingMasterDataVersion<AccountingAccount> _account(sqlite.Row r) =>
    AccountingMasterDataVersion(value:AccountingAccount(
      id:r['account_id'] as String,code:r['account_code'] as String,name:r['name'] as String,
      type:AccountingAccountType.values.byName(r['account_type'] as String),
      parentId:r['parent_id'] as String?,isActive:(r['is_active'] as int)==1,
      allowPosting:(r['allow_posting'] as int)==1,
      reportSection:r['report_section']==null ? null :
        AccountingReportSection.values.byName(r['report_section'] as String),
      cashFlowCategory:AccountingCashFlowCategory.values.byName(r['cash_flow_category'] as String),
      taxTag:r['tax_tag'] as String?,currencyCode:r['currency_code'] as String,
      entityId:r['entity_id'] as String?,branchId:r['branch_id'] as String?,
    ),revision:r['revision'] as int);

  AccountingMasterDataVersion<FinancialPeriod> _period(sqlite.Row r) =>
    AccountingMasterDataVersion(value:FinancialPeriod(
      key:r['period_key'] as String,label:r['label'] as String,
      startsOn:DateTime.parse(r['starts_on'] as String),endsOn:DateTime.parse(r['ends_on'] as String),
      status:FinancialPeriodStatus.values.byName(r['status'] as String),
    ),revision:r['revision'] as int);

  List<Object?> _accountValues(AccountingAccount a) => [
    a.id,a.code.trim(),_canonical(a.code),a.name.trim(),a.type.name,a.parentId,
    a.isActive?1:0,a.allowPosting?1:0,a.reportSection?.name,a.cashFlowCategory.name,
    a.taxTag,a.currencyCode.trim().toUpperCase(),a.entityId,a.branchId,
  ];
  List<Object?> _periodValues(FinancialPeriod p) =>
    [p.key,p.label,_date(p.startsOn),_date(p.endsOn),p.status.name];
}

String _canonical(String code)=>code.trim().toUpperCase();
String _date(DateTime value) {
  final d=DateTime(value.year,value.month,value.day);
  return d.year.toString().padLeft(4,'0') + '-' +
      d.month.toString().padLeft(2,'0') + '-' + d.day.toString().padLeft(2,'0');
}
