import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:ky_accounting/accounting/accounting_core/models/exact_ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/models/ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/accounting_posting_transaction.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/exact_accounting_posting_transaction.dart';

/// SQLite persistence for exact-money postings. Uses a separate table family
/// and migration marker; legacy schema and payloads are never rewritten.
final class SqliteExactAccountingPostingUnitOfWork
    implements ExactAccountingPostingUnitOfWork {
  static const schemaVersion = 1;
  final sqlite.Database _database;
  final bool _ownsDatabase;
  bool _closed = false;
  bool _transactionActive = false;

  SqliteExactAccountingPostingUnitOfWork._(
    this._database, {required bool ownsDatabase}
  ) : _ownsDatabase = ownsDatabase {
    _migrate();
  }

  factory SqliteExactAccountingPostingUnitOfWork.open(String path) {
    File(path).parent.createSync(recursive: true);
    final db = sqlite.sqlite3.open(path);
    try {
      return SqliteExactAccountingPostingUnitOfWork._(db, ownsDatabase: true);
    } on Object {
      db.dispose();
      rethrow;
    }
  }

  factory SqliteExactAccountingPostingUnitOfWork.fromDatabase(sqlite.Database db) =>
      SqliteExactAccountingPostingUnitOfWork._(db, ownsDatabase: false);

  void _migrate() {
    _database.execute('PRAGMA foreign_keys = ON');
    _database.execute('PRAGMA busy_timeout = 5000');
    _database.execute('PRAGMA journal_mode = WAL');
    _database.execute('''
      CREATE TABLE IF NOT EXISTS exact_accounting_schema (
        singleton INTEGER PRIMARY KEY CHECK(singleton = 1),
        version INTEGER NOT NULL
      )
    ''');
    final versions = _database.select(
      'SELECT version FROM exact_accounting_schema WHERE singleton = 1'
    );
    final current = versions.isEmpty ? 0 : versions.single['version'] as int;
    if (current > schemaVersion) {
      throw StateError('Exact accounting schema $current is newer than supported $schemaVersion.');
    }
    if (current == schemaVersion) return;
    _database.execute('BEGIN IMMEDIATE');
    try {
      _database.execute('''
        CREATE TABLE IF NOT EXISTS exact_accounting_postings (
          posting_id TEXT PRIMARY KEY NOT NULL,
          tenant_id TEXT NOT NULL,
          company_id TEXT NOT NULL,
          schema_version INTEGER NOT NULL,
          posting_json TEXT NOT NULL,
          content_fingerprint TEXT NOT NULL,
          inserted_at_micros INTEGER NOT NULL,
          UNIQUE(tenant_id, company_id, posting_id)
        )
      ''');
      _database.execute('''
        CREATE TABLE IF NOT EXISTS exact_accounting_posting_idempotency (
          tenant_id TEXT NOT NULL,
          company_id TEXT NOT NULL,
          source_system TEXT NOT NULL,
          source_type TEXT NOT NULL,
          source_id TEXT NOT NULL,
          event_version INTEGER NOT NULL CHECK(event_version > 0),
          content_fingerprint TEXT NOT NULL,
          posting_id TEXT NOT NULL UNIQUE,
          recorded_at_micros INTEGER NOT NULL,
          PRIMARY KEY(tenant_id, company_id, source_system, source_type, source_id, event_version),
          FOREIGN KEY(tenant_id, company_id, posting_id)
            REFERENCES exact_accounting_postings(tenant_id, company_id, posting_id)
        )
      ''');
      _database.execute('''
        CREATE TABLE IF NOT EXISTS exact_accounting_posting_audit (
          audit_id TEXT PRIMARY KEY NOT NULL,
          tenant_id TEXT NOT NULL, company_id TEXT NOT NULL,
          source_system TEXT NOT NULL, source_type TEXT NOT NULL,
          source_id TEXT NOT NULL, event_version INTEGER NOT NULL,
          posting_id TEXT NOT NULL, actor_id TEXT NOT NULL, action TEXT NOT NULL,
          occurred_at_micros INTEGER NOT NULL, details_json TEXT NOT NULL,
          FOREIGN KEY(tenant_id, company_id, posting_id)
            REFERENCES exact_accounting_postings(tenant_id, company_id, posting_id)
        )
      ''');
      _database.execute('''
        CREATE TABLE IF NOT EXISTS exact_accounting_posting_outbox (
          event_id TEXT PRIMARY KEY NOT NULL,
          tenant_id TEXT NOT NULL, company_id TEXT NOT NULL,
          aggregate_id TEXT NOT NULL, event_type TEXT NOT NULL,
          occurred_at_micros INTEGER NOT NULL, payload_json TEXT NOT NULL,
          FOREIGN KEY(tenant_id, company_id, aggregate_id)
            REFERENCES exact_accounting_postings(tenant_id, company_id, posting_id)
        )
      ''');
      _database.execute('''
        CREATE INDEX IF NOT EXISTS idx_exact_accounting_outbox_order
        ON exact_accounting_posting_outbox(tenant_id, company_id, occurred_at_micros, event_id)
      ''');
      _database.execute('''
        INSERT INTO exact_accounting_schema(singleton, version) VALUES (1, $schemaVersion)
        ON CONFLICT(singleton) DO UPDATE SET version = excluded.version
      ''');
      _database.execute('COMMIT');
    } on Object {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  @override
  Future<T> runExactInTransaction<T>(
    Future<T> Function(ExactAccountingPostingTransaction transaction) action,
  ) async {
    _ensureOpen();
    if (_transactionActive) {
      throw StateError('Nested or overlapping exact accounting transactions are not supported.');
    }
    _database.execute('BEGIN IMMEDIATE');
    _transactionActive = true;
    final transaction = _SqliteExactAccountingPostingTransaction(
      _database,
      () => _transactionActive && !_closed,
    );
    try {
      final result = await action(transaction);
      _database.execute('COMMIT');
      return result;
    } on Object {
      _database.execute('ROLLBACK');
      rethrow;
    } finally {
      transaction.invalidate();
      _transactionActive = false;
    }
  }

  /// Returns only committed outbox messages within an explicit tenant/company scope.
  Future<List<Map<String, Object?>>> readExactOutbox({
    required String tenantId,
    required String companyId,
    int limit = 100,
  }) async {
    _ensureOpen();
    if (tenantId.trim().isEmpty || companyId.trim().isEmpty || limit < 1) {
      throw ArgumentError('Tenant, company and positive limit are required.');
    }
    final rows = _database.select('''
      SELECT event_id, aggregate_id, event_type, occurred_at_micros, payload_json
      FROM exact_accounting_posting_outbox
      WHERE tenant_id = ? AND company_id = ?
      ORDER BY occurred_at_micros, event_id LIMIT ?
    ''', [tenantId, companyId, limit]);
    return rows.map((row) => Map<String, Object?>.from(row)).toList(growable: false);
  }

  Future<void> close() async {
    if (_closed) return;
    if (_transactionActive) {
      throw StateError('Cannot close exact accounting SQLite while a transaction is active.');
    }
    _closed = true;
    if (_ownsDatabase) _database.dispose();
  }

  void _ensureOpen() {
    if (_closed) throw StateError('Exact accounting SQLite unit of work is closed.');
  }
}

final class _SqliteExactAccountingPostingTransaction
    implements ExactAccountingPostingTransaction {
  final sqlite.Database _db;
  final bool Function() _isActive;
  bool _invalidated = false;

  _SqliteExactAccountingPostingTransaction(this._db, this._isActive);

  void invalidate() => _invalidated = true;

  void _ensureActive() {
    if (_invalidated || !_isActive()) {
      throw StateError('The exact accounting transaction is no longer active.');
    }
  }

  @override
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source) async {
    _ensureActive();
    final rows = _db.select('''
      SELECT p.posting_json
      FROM exact_accounting_posting_idempotency i
      JOIN exact_accounting_postings p
        ON p.tenant_id = i.tenant_id AND p.company_id = i.company_id AND p.posting_id = i.posting_id
      WHERE i.tenant_id = ? AND i.company_id = ? AND i.source_system = ?
        AND i.source_type = ? AND i.source_id = ? AND i.event_version = ?
    ''', _sourceArgs(source));
    if (rows.isEmpty) return null;
    return ExactLedgerPosting.fromJson(
      Map<String, Object?>.from(jsonDecode(rows.single['posting_json'] as String) as Map)
    );
  }

  @override
  Future<PostingIdempotencyRecord?> findExactIdempotencyRecord(PostingSourceIdentity source) async {
    _ensureActive();
    final rows = _db.select('''
      SELECT content_fingerprint, posting_id, recorded_at_micros
      FROM exact_accounting_posting_idempotency
      WHERE tenant_id = ? AND company_id = ? AND source_system = ?
        AND source_type = ? AND source_id = ? AND event_version = ?
    ''', _sourceArgs(source));
    if (rows.isEmpty) return null;
    final row = rows.single;
    return PostingIdempotencyRecord(
      source: source,
      contentFingerprint: row['content_fingerprint'] as String,
      postingId: row['posting_id'] as String,
      recordedAt: DateTime.fromMicrosecondsSinceEpoch(
        row['recorded_at_micros'] as int, isUtc: true
      ),
    );
  }

  @override
  Future<void> insertExactPosting(PostingSourceIdentity source, ExactLedgerPosting posting) async {
    _ensureActive();
    _db.execute('''
      INSERT INTO exact_accounting_postings(
        posting_id, tenant_id, company_id, schema_version, posting_json,
        content_fingerprint, inserted_at_micros
      ) VALUES (?, ?, ?, ?, ?, ?, ?)
    ''', [
      posting.id, source.tenantId, source.companyId, ExactLedgerPosting.schemaVersion,
      jsonEncode(posting.toJson()), posting.contentFingerprint,
      posting.postedAt.toUtc().microsecondsSinceEpoch,
    ]);
  }

  @override
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record) async {
    _ensureActive();
    _db.execute('''
      INSERT INTO exact_accounting_posting_idempotency(
        tenant_id, company_id, source_system, source_type, source_id, event_version,
        content_fingerprint, posting_id, recorded_at_micros
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''', [
      ..._sourceArgs(record.source), record.contentFingerprint, record.postingId,
      record.recordedAt.toUtc().microsecondsSinceEpoch,
    ]);
  }

  @override
  Future<void> appendExactAuditRecord(AccountingPostingAuditRecord record) async {
    _ensureActive();
    _db.execute('''
      INSERT INTO exact_accounting_posting_audit(
        audit_id, tenant_id, company_id, source_system, source_type, source_id,
        event_version, posting_id, actor_id, action, occurred_at_micros, details_json
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''', [
      record.id, ..._sourceArgs(record.source), record.postingId, record.actorId,
      record.action, record.occurredAt.toUtc().microsecondsSinceEpoch, record.detailsJson,
    ]);
  }

  @override
  Future<void> appendExactOutboxMessage(AccountingPostingOutboxMessage message) async {
    _ensureActive();
    final rows = _db.select(
      'SELECT tenant_id, company_id FROM exact_accounting_postings WHERE posting_id = ?',
      [message.aggregateId],
    );
    if (rows.isEmpty) throw StateError('Exact outbox aggregate does not exist.');
    _db.execute('''
      INSERT INTO exact_accounting_posting_outbox(
        event_id, tenant_id, company_id, aggregate_id, event_type,
        occurred_at_micros, payload_json
      ) VALUES (?, ?, ?, ?, ?, ?, ?)
    ''', [
      message.eventId, rows.single['tenant_id'], rows.single['company_id'],
      message.aggregateId, message.eventType,
      message.occurredAt.toUtc().microsecondsSinceEpoch, message.payloadJson,
    ]);
  }

  // Legacy methods are intentionally rejected to prevent mixing double-based
  // records with exact-money postings in one workflow.
  @override
  Future<LedgerPosting?> findPostingBySource(PostingSourceIdentity source) =>
      Future.error(UnsupportedError('Use the exact-money posting API.'));

  @override
  Future<void> insertPosting(LedgerPosting posting) =>
      Future.error(UnsupportedError('Use the exact-money posting API.'));

  @override
  Future<void> insertIdempotencyRecord(PostingIdempotencyRecord record) =>
      Future.error(UnsupportedError('Use the exact-money posting API.'));

  @override
  Future<void> appendAuditRecord(AccountingPostingAuditRecord record) =>
      Future.error(UnsupportedError('Use appendExactAuditRecord.'));

  @override
  Future<void> appendOutboxMessage(AccountingPostingOutboxMessage message) =>
      Future.error(UnsupportedError('Use appendExactOutboxMessage.'));
}

List<Object?> _sourceArgs(PostingSourceIdentity source) => [
  source.tenantId, source.companyId, source.sourceSystem, source.sourceType,
  source.sourceId, source.eventVersion,
];
