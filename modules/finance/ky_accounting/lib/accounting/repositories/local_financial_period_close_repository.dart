import 'dart:async';

import '../accounting_core/ports/finance_snapshot_storage.dart';
import '../models/financial_period_close.dart';
import '../models/financial_period_close_audit.dart';
import 'financial_period_close_repository.dart';

typedef FinancialPeriodCloseSnapshotStore = FinanceSnapshotStore;

class LocalFinancialPeriodCloseRepository
    extends InMemoryFinancialPeriodCloseRepository
    implements HydratableFinancialPeriodCloseRepository {
  final FinancialPeriodCloseSnapshotStore store;
  Future<void>? _hydrateFuture;
  Future<void>? _persistFuture;
  bool _dirtyDuringHydrate = false;

  LocalFinancialPeriodCloseRepository({
    required this.store,
    super.records,
    super.auditEvents,
  });

  @override
  Future<void> hydrate() => _hydrateFuture ??= _hydrateFromStore();

  @override
  Future<void> persist() => _queuePersist();

  @override
  void upsertRecord(FinancialPeriodCloseRecord record) {
    super.upsertRecord(record);
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
  }

  @override
  void appendAuditEvent(FinancialPeriodCloseAuditEvent event) {
    super.appendAuditEvent(event);
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
  }

  @override
  void clear() {
    super.clear();
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
  }

  Future<void> _hydrateFromStore() async {
    final data = await store.read();
    if (data == null) return;
    final snapshot = FinancialPeriodCloseRepositorySnapshot.fromJson(data);
    if (_dirtyDuringHydrate) {
      await _queuePersist();
      return;
    }
    replaceAll(records: snapshot.records, auditEvents: snapshot.auditEvents);
  }

  Future<void> _queuePersist() {
    final pending = _persistFuture?.catchError((_) {}) ?? Future<void>.value();
    return _persistFuture = pending.then((_) {
      return store.write(
        FinancialPeriodCloseRepositorySnapshot(
          records: loadRecords(),
          auditEvents: loadAuditEvents(),
        ).toJson(),
      );
    });
  }
}

class FinancialPeriodCloseRepositorySnapshot {
  final Map<String, FinancialPeriodCloseRecord> records;
  final List<FinancialPeriodCloseAuditEvent> auditEvents;

  const FinancialPeriodCloseRepositorySnapshot({
    required this.records,
    required this.auditEvents,
  });

  /// Compatibility decoder for existing local snapshot hydration.
  ///
  /// Keep this permissive behavior until host snapshots are inventoried.
  /// Migration/import code must use [fromJsonStrict].
  factory FinancialPeriodCloseRepositorySnapshot.fromJson(
    Map<String, dynamic> json,
  ) {
    final records = <String, FinancialPeriodCloseRecord>{};
    final rawRecords = json['records'];
    if (rawRecords is Map) {
      for (final entry in rawRecords.entries) {
        final value = _asJsonMap(entry.value);
        if (value != null) {
          final record = FinancialPeriodCloseRecord.fromJson(value);
          records[entry.key.toString()] = record;
        }
      }
    }
    final auditEvents = <FinancialPeriodCloseAuditEvent>[];
    final rawEvents = json['auditEvents'];
    if (rawEvents is Iterable) {
      for (final rawEvent in rawEvents) {
        final value = _asJsonMap(rawEvent);
        if (value != null) {
          auditEvents.add(FinancialPeriodCloseAuditEvent.fromJson(value));
        }
      }
    }
    return FinancialPeriodCloseRepositorySnapshot(
      records: records,
      auditEvents: auditEvents,
    );
  }

  /// Strict migration/import decoder. It never silently drops malformed
  /// records, defaults unknown enum values, or invents missing timestamps.
  factory FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
    Map<String, dynamic> json,
  ) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException(
        'Unsupported financial-period snapshot schemaVersion; expected 1.',
      );
    }
    final rawRecords = json['records'];
    if (rawRecords is! Map) {
      throw const FormatException(
        'Financial-period snapshot records must be an object.',
      );
    }

    final records = <String, FinancialPeriodCloseRecord>{};
    for (final entry in rawRecords.entries) {
      if (entry.key is! String || (entry.key as String).trim().isEmpty) {
        throw const FormatException(
          'Financial-period snapshot contains an empty or non-string record key.',
        );
      }
      final key = entry.key as String;
      final value = _strictJsonMap(entry.value, 'records.$key');
      _validateStrictPeriodRecord(value, 'records.$key');
      final record = FinancialPeriodCloseRecord.fromJson(value);
      if (record.periodKey != key) {
        throw FormatException(
          'Snapshot key "' + key + '" does not match record periodKey "' +
          record.periodKey + '".',
        );
      }
      records[key] = record;
    }

    final rawEvents = json['auditEvents'];
    if (rawEvents is! List) {
      throw const FormatException(
        'Financial-period snapshot auditEvents must be an array.',
      );
    }
    final auditEvents = <FinancialPeriodCloseAuditEvent>[];
    for (var index = 0; index < rawEvents.length; index++) {
      final value = _strictJsonMap(rawEvents[index], 'auditEvents[$index]');
      _validateStrictAuditEvent(value, 'auditEvents[$index]');
      auditEvents.add(FinancialPeriodCloseAuditEvent.fromJson(value));
    }
    return FinancialPeriodCloseRepositorySnapshot(
      records: records,
      auditEvents: auditEvents,
    );
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'records': records.map((key, value) => MapEntry(key, value.toJson())),
    'auditEvents': auditEvents.map((event) => event.toJson()).toList(),
  };
}

Map<String, dynamic>? _asJsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

Map<String, dynamic> _strictJsonMap(Object? value, String path) {
  if (value is! Map) throw FormatException('$path must be an object.');
  final result = <String, dynamic>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw FormatException('$path contains a non-string field name.');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

void _validateStrictPeriodRecord(Map<String, dynamic> value, String path) {
  _requireNonEmptyString(value, 'periodKey', path);
  _requireNonEmptyString(value, 'periodLabel', path);
  final status = value['status'];
  if (status is! String ||
      !const {'open', 'closed', 'reopened'}.contains(status)) {
    throw FormatException('$path.status is missing or unrecognized.');
  }
  final generatedAt = value['reportGeneratedAt'];
  if (generatedAt is! String) {
    throw FormatException('$path.reportGeneratedAt is required.');
  }
  _parseStrictDate(generatedAt, '$path.reportGeneratedAt');
  final start = _optionalStrictDate(value, 'periodStart', path);
  final end = _optionalStrictDate(value, 'periodEnd', path);
  if (start != null && end != null && start.isAfter(end)) {
    throw FormatException('$path has reversed period boundaries.');
  }
  final ratio = value['checklistReadinessRatio'];
  if (ratio is! num || !ratio.toDouble().isFinite) {
    throw FormatException('$path.checklistReadinessRatio must be finite.');
  }
  final blockers = value['blockerCount'];
  if (blockers is! int || blockers < 0) {
    throw FormatException('$path.blockerCount must be a non-negative integer.');
  }
  _validateOptionalStringFields(value, const [
    'closedBy', 'reopenedBy', 'reopenReason', 'reportPackageHash',
    'reportPackageHashAlgorithm', 'closingEntryPostingId',
    'closingEntryReference',
  ], path);
  _optionalStrictDate(value, 'closedAt', path);
  _optionalStrictDate(value, 'reopenedAt', path);
  _optionalStrictDate(value, 'closingEntryPostedAt', path);
}

void _validateStrictAuditEvent(Map<String, dynamic> value, String path) {
  _requireNonEmptyString(value, 'id', path);
  _requireNonEmptyString(value, 'periodKey', path);
  _requireNonEmptyString(value, 'periodLabel', path);
  _requireNonEmptyString(value, 'actor', path);
  final action = value['action'];
  if (action is! String || !const {'closed', 'reopened'}.contains(action)) {
    throw FormatException('$path.action is missing or unrecognized.');
  }
  final occurredAt = value['occurredAt'];
  if (occurredAt is! String) {
    throw FormatException('$path.occurredAt is required.');
  }
  _parseStrictDate(occurredAt, '$path.occurredAt');
  final ratio = value['checklistReadinessRatio'];
  if (ratio is! num || !ratio.toDouble().isFinite) {
    throw FormatException('$path.checklistReadinessRatio must be finite.');
  }
  final blockers = value['blockerCount'];
  if (blockers is! int || blockers < 0) {
    throw FormatException('$path.blockerCount must be a non-negative integer.');
  }
  _validateOptionalStringFields(value, const [
    'reason', 'reportPackageHash', 'reportPackageHashAlgorithm',
    'closingEntryPostingId', 'closingEntryReference',
  ], path);
  _optionalStrictDate(value, 'closingEntryPostedAt', path);
}

void _requireNonEmptyString(
  Map<String, dynamic> value,
  String field,
  String path,
) {
  final item = value[field];
  if (item is! String || item.trim().isEmpty) {
    throw FormatException('$path.$field is required and must be non-empty.');
  }
}

void _validateOptionalStringFields(
  Map<String, dynamic> value,
  List<String> fields,
  String path,
) {
  for (final field in fields) {
    final item = value[field];
    if (item != null && item is! String) {
      throw FormatException('$path.$field must be a string or null.');
    }
  }
}

DateTime? _optionalStrictDate(
  Map<String, dynamic> value,
  String field,
  String path,
) {
  final item = value[field];
  if (item == null) return null;
  if (item is! String) {
    throw FormatException('$path.$field must be an ISO-8601 string or null.');
  }
  return _parseStrictDate(item, '$path.$field');
}

DateTime _parseStrictDate(String value, String path) {
  try {
    return DateTime.parse(value);
  } on FormatException {
    throw FormatException('$path is not a valid ISO-8601 timestamp.');
  }
}
