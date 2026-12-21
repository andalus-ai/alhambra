import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/repositories/local_financial_period_close_repository.dart';

Map<String, dynamic> _record({
  String status = 'closed',
  String periodKey = '2026-01',
  String reportGeneratedAt = '2026-02-01T00:00:00.000Z',
}) => {
  'periodKey': periodKey,
  'periodLabel': 'January 2026',
  'periodStart': '2026-01-01T00:00:00.000Z',
  'periodEnd': '2026-01-31T00:00:00.000Z',
  'status': status,
  'closedAt': '2026-02-01T00:00:00.000Z',
  'closedBy': 'operator-1',
  'reopenedAt': null,
  'reopenedBy': null,
  'reopenReason': null,
  'checklistReadinessRatio': 1.0,
  'blockerCount': 0,
  'reportGeneratedAt': reportGeneratedAt,
  'reportPackageHash': 'abc123',
  'reportPackageHashAlgorithm': 'sha256',
  'closingEntryPostingId': 'posting-1',
  'closingEntryReference': 'CLOSE-2026-01',
  'closingEntryPostedAt': '2026-02-01T00:00:00.000Z',
};

Map<String, dynamic> _event({String action = 'closed'}) => {
  'id': 'audit-1',
  'periodKey': '2026-01',
  'periodLabel': 'January 2026',
  'action': action,
  'occurredAt': '2026-02-01T00:00:00.000Z',
  'actor': 'operator-1',
  'reason': null,
  'checklistReadinessRatio': 1.0,
  'blockerCount': 0,
  'reportPackageHash': 'abc123',
  'reportPackageHashAlgorithm': 'sha256',
  'closingEntryPostingId': 'posting-1',
  'closingEntryReference': 'CLOSE-2026-01',
  'closingEntryPostedAt': '2026-02-01T00:00:00.000Z',
};

Map<String, dynamic> _snapshot({
  int schemaVersion = 1,
  Map<String, dynamic>? records,
  List<Map<String, dynamic>>? auditEvents,
}) => {
  'schemaVersion': schemaVersion,
  'records': records ?? {'2026-01': _record()},
  'auditEvents': auditEvents ?? [_event()],
};

void main() {
  group('FinancialPeriodCloseRepositorySnapshot.fromJsonStrict', () {
    test('round-trips a complete version 1 snapshot', () {
      final decoded = FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
        _snapshot(),
      );

      expect(decoded.records.keys, ['2026-01']);
      expect(decoded.records['2026-01']!.status.name, 'closed');
      expect(decoded.auditEvents.single.action.name, 'closed');
      expect(
        FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          decoded.toJson(),
        ).toJson(),
        decoded.toJson(),
      );
    });

    test('rejects unknown or missing schema versions', () {
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(schemaVersion: 2),
        ),
        throwsFormatException,
      );
      final missing = _snapshot()..remove('schemaVersion');
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(missing),
        throwsFormatException,
      );
    });

    test('rejects missing collections and malformed record entries', () {
      final noRecords = _snapshot()..remove('records');
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(noRecords),
        throwsFormatException,
      );
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': 'not-an-object'}),
        ),
        throwsFormatException,
      );
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': _record(periodKey: 'other-period')}),
        ),
        throwsFormatException,
      );
    });

    test('rejects unknown statuses instead of defaulting to open', () {
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': _record(status: 'archived')}),
        ),
        throwsFormatException,
      );
    });

    test('rejects missing report timestamp instead of inventing now', () {
      final record = _record()..remove('reportGeneratedAt');
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': record}),
        ),
        throwsFormatException,
      );
    });

    test('rejects reversed period boundaries and invalid timestamps', () {
      final reversed = _record()
        ..['periodStart'] = '2026-02-01T00:00:00.000Z'
        ..['periodEnd'] = '2026-01-01T00:00:00.000Z';
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': reversed}),
        ),
        throwsFormatException,
      );

      final invalidTimestamp = _record()
        ..['reportGeneratedAt'] = 'not-a-date';
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': invalidTimestamp}),
        ),
        throwsFormatException,
      );
    });

    test('rejects malformed audit events and unknown actions', () {
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(auditEvents: [_event(action: 'deleted')]),
        ),
        throwsFormatException,
      );
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(auditEvents: [{'id': 'incomplete'}]),
        ),
        throwsFormatException,
      );
    });

    test('rejects non-finite ratios and negative blocker counts', () {
      final nonFinite = _record()..['checklistReadinessRatio'] = double.infinity;
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': nonFinite}),
        ),
        throwsFormatException,
      );
      final negative = _record()..['blockerCount'] = -1;
      expect(
        () => FinancialPeriodCloseRepositorySnapshot.fromJsonStrict(
          _snapshot(records: {'2026-01': negative}),
        ),
        throwsFormatException,
      );
    });

    test('legacy decoder remains available for existing host hydration', () {
      final legacy = _snapshot(
        records: {
          '2026-01': _record(status: 'legacy-unknown-status')
            ..remove('reportGeneratedAt'),
        },
      )..remove('schemaVersion');

      final decoded = FinancialPeriodCloseRepositorySnapshot.fromJson(legacy);

      expect(decoded.records['2026-01']!.status.name, 'open');
    });
  });
}
