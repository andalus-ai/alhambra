import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../models/ledger_posting.dart';
import '../ports/accounting_posting_transaction.dart';

/// SQLite implementation of the accounting posting unit of work.
///
/// BEGIN IMMEDIATE serializes writers before replay lookup. Use durable local
/// storage only; multi-host deployments need a server database adapter.
final class SqliteAccountingPostingUnitOfWork
    implements AccountingPostingUnitOfWork {
  static const schemaVersion = 1;

  final sqlite.Database _database;
  final bool _ownsDatabase;
  bool _closed = false;

  SqliteAccountingPostingUnitOfWork._(this._database, {required bool ownsDatabase})
      : _ownsDatabase = ownsDatabase {
    _migrate();
  }

  factory SqliteAccountingPostingUnitOfWork.open(String path) {
    File(path).parent.createSync(recursive: true);
    final database = sqlite.sqlite3.open(path);
    try {
      return SqliteAccountingPostingUnitOfWork._(database, ownsDatabase: true);
    } on Object {
      database.dispose();
      rethrow;
    }
  }

  factory SqliteAccountingPostingUnitOfWork.fromDatabase(sqlite.Database database) =>
      SqliteAccountingPostingUnitOfWork._(database, ownsDatabase: false);

  void _migrate() {
    _database.execute('PRAGMA foreign_keys = ON');
    _database.execute('PRAGMA busy_timeout = 5000');
    _database.execute('PRAGMA journal_mode = WAL');
    final current = _database.select('PRAGMA user_version').single['user_version'] as int;
    if (current > schemaVersion) {
      throw StateError('Accounting schema $current is newer than supported $schemaVersion.');
    }
    if (current != 0) return;
    _database.execute('BEGIN IMMEDIATE');
    try {
      _database.execute('''
        CREATE TABLE accounting_postings (
          posting_id TEXT PRIMARY KEY NOT NULL,
          posting_json TEXT NOT NULL,
          inserted_at_micros INTEGER NOT NULL
        )
      ''');
      _database.execute('''
        CREATE TABLE accounting_posting_idempotency (
          tenant_id TEXT NOT NULL, company_id TEXT NOT NULL,
          source_system TEXT NOT NULL, source_type TEXT NOT NULL,
          source_id TEXT NOT NULL, event_version INTEGER NOT NULL CHECK(event_version > 0),
          content_fingerprint TEXT NOT NULL, posting_id TEXT NOT NULL UNIQUE,
          recorded_at_micros INTEGER NOT NULL,
          PRIMARY KEY(tenant_id, company_id, source_system, source_type, source_id, event_version),
          FOREIGN KEY(posting_id) REFERENCES accounting_postings(posting_id)
        )
      ''');
      _database.execute('''
        CREATE TABLE accounting_posting_audit (
          audit_id TEXT PRIMARY KEY NOT NULL,
          tenant_id TEXT NOT NULL, company_id TEXT NOT NULL,
          source_system TEXT NOT NULL, source_type TEXT NOT NULL,
          source_id TEXT NOT NULL, event_version INTEGER NOT NULL,
          posting_id TEXT NOT NULL, actor_id TEXT NOT NULL, action TEXT NOT NULL,
          occurred_at_micros INTEGER NOT NULL, details_json TEXT NOT NULL,
          FOREIGN KEY(posting_id) REFERENCES accounting_postings(posting_id)
        )
      ''');
      _database.execute('''
        CREATE TABLE accounting_posting_outbox (
          event_id TEXT PRIMARY KEY NOT NULL, aggregate_id TEXT NOT NULL,
          event_type TEXT NOT NULL, occurred_at_micros INTEGER NOT NULL,
          payload_json TEXT NOT NULL,
          FOREIGN KEY(aggregate_id) REFERENCES accounting_postings(posting_id)
        )
      ''');
      _database.execute('CREATE INDEX idx_accounting_outbox_time ON accounting_posting_outbox(occurred_at_micros, event_id)');
      _database.execute('PRAGMA user_version = $schemaVersion');
      _database.execute('COMMIT');
    } on Object {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  @override
  Future<T> runInTransaction<T>(
    Future<T> Function(AccountingPostingTransaction transaction) action,
  ) async {
    _ensureOpen();
    _database.execute('BEGIN IMMEDIATE');
    try {
      final result = await action(_SqliteAccountingPostingTransaction(_database));
      _database.execute('COMMIT');
      return result;
    } on Object {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  /// Returns committed outbox rows. Dispatch leases/retries/DLQ are separate.
  Future<List<Map<String, Object?>>> readOutbox({int limit = 100}) async {
    _ensureOpen();
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    final rows = _database.select(
      'SELECT event_id, aggregate_id, event_type, occurred_at_micros, payload_json '
      'FROM accounting_posting_outbox ORDER BY occurred_at_micros, event_id LIMIT ?',
      [limit],
    );
    return rows.map((row) => Map<String, Object?>.from(row)).toList(growable: false);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (_ownsDatabase) _database.dispose();
  }

  void _ensureOpen() {
    if (_closed) throw StateError('Accounting SQLite unit of work is closed.');
  }
}

final class _SqliteAccountingPostingTransaction implements AccountingPostingTransaction {
  final sqlite.Database _database;
  _SqliteAccountingPostingTransaction(this._database);

  @override
  Future<LedgerPosting?> findPostingBySource(PostingSourceIdentity source) async {
    final rows = _database.select('''
      SELECT p.posting_json FROM accounting_posting_idempotency i
      JOIN accounting_postings p ON p.posting_id = i.posting_id
      WHERE i.tenant_id = ? AND i.company_id = ? AND i.source_system = ?
        AND i.source_type = ? AND i.source_id = ? AND i.event_version = ?
    ''', _sourceArgs(source));
    if (rows.isEmpty) return null;
    return LedgerPosting.fromJson(
      Map<String, dynamic>.from(jsonDecode(rows.single['posting_json'] as String) as Map),
    );
  }

  @override
  Future<void> insertPosting(LedgerPosting posting) async {
    _database.execute(
      'INSERT INTO accounting_postings(posting_id, posting_json, inserted_at_micros) VALUES (?, ?, ?)',
      [posting.id, jsonEncode(posting.toJson()), posting.postedAt.toUtc().microsecondsSinceEpoch],
    );
  }

  @override
  Future<void> insertIdempotencyRecord(PostingIdempotencyRecord record) async {
    _database.execute('''
      INSERT INTO accounting_posting_idempotency(
        tenant_id, company_id, source_system, source_type, source_id, event_version,
        content_fingerprint, posting_id, recorded_at_micros
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''', [
      ..._sourceArgs(record.source), record.contentFingerprint, record.postingId,
      record.recordedAt.toUtc().microsecondsSinceEpoch,
    ]);
  }

  @override
  Future<void> appendAuditRecord(AccountingPostingAuditRecord record) async {
    _database.execute('''
      INSERT INTO accounting_posting_audit(
        audit_id, tenant_id, company_id, source_system, source_type, source_id,
        event_version, posting_id, actor_id, action, occurred_at_micros, details_json
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''', [
      record.id, ..._sourceArgs(record.source), record.postingId, record.actorId,
      record.action, record.occurredAt.toUtc().microsecondsSinceEpoch, record.detailsJson,
    ]);
  }

  @override
  Future<void> appendOutboxMessage(AccountingPostingOutboxMessage message) async {
    _database.execute('''
      INSERT INTO accounting_posting_outbox(
        event_id, aggregate_id, event_type, occurred_at_micros, payload_json
      ) VALUES (?, ?, ?, ?, ?)
    ''', [
      message.eventId, message.aggregateId, message.eventType,
      message.occurredAt.toUtc().microsecondsSinceEpoch, message.payloadJson,
    ]);
  }
}

List<Object?> _sourceArgs(PostingSourceIdentity source) => [
  source.tenantId, source.companyId, source.sourceSystem, source.sourceType,
  source.sourceId, source.eventVersion,
];
