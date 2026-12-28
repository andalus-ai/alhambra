import 'package:alhambra_accounting/alhambra_accounting.dart';
import 'package:test/test.dart';

void main() {
  group('Accounting master-data contracts', () {
    test('versioned records require positive revisions', () {
      const version = AccountingMasterDataVersion<String>(
        value: 'cash', revision: 1,
      );
      expect(version.revision, 1);
      expect(
        () => AccountingMasterDataVersion<String>(value: 'cash', revision: 0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('period reopen audit requires a reason', () {
      expect(
        () => FinancialPeriodAuditEvent(
          id: 'audit-1',
          periodKey: '2027-01',
          action: FinancialPeriodAuditAction.reopened,
          occurredAt: DateTime.utc(2027, 2, 1),
          actorId: 'operator-1',
          idempotencyKey: 'request-1',
        ),
        throwsArgumentError,
      );
    });

    test('audit evidence validates report and closing-entry metadata', () {
      expect(
        () => FinancialPeriodAuditEvent(
          id: 'audit-2',
          periodKey: '2027-01',
          action: FinancialPeriodAuditAction.closed,
          occurredAt: DateTime.utc(2027, 2, 1),
          actorId: 'operator-1',
          idempotencyKey: 'request-2',
          reportPackageHash: 'abc123',
        ),
        throwsArgumentError,
      );
      expect(
        () => FinancialPeriodAuditEvent(
          id: 'audit-3',
          periodKey: '2027-01',
          action: FinancialPeriodAuditAction.closed,
          occurredAt: DateTime.utc(2027, 2, 1),
          actorId: 'operator-1',
          idempotencyKey: 'request-3',
          closingEntryPostedAt: DateTime.utc(2027, 2, 1),
        ),
        throwsArgumentError,
      );
    });

    test('outbox payload is immutable after construction', () {
      final payload = <String, Object?>{'periodKey': '2027-01'};
      final message = AccountingMasterDataOutboxMessage(
        id: 'outbox-1', aggregateType: 'financial-period',
        aggregateId: '2027-01', eventType: 'accounting.period.closed',
        occurredAt: DateTime.utc(2027, 2, 1), idempotencyKey: 'event-1',
        payload: payload,
      );
      payload['periodKey'] = 'tampered';
      expect(message.payload['periodKey'], '2027-01');
      expect(() => message.payload['periodKey'] = 'tampered', throwsUnsupportedError);
    });

    test('reopen audit accepts a reason and complete evidence', () {
      final event = FinancialPeriodAuditEvent(
        id: 'audit-4',
        periodKey: '2027-01',
        action: FinancialPeriodAuditAction.reopened,
        occurredAt: DateTime.utc(2027, 2, 2),
        actorId: 'controller-1',
        idempotencyKey: 'request-4',
        reason: 'Approved adjustment',
      );
      expect(event.reason, 'Approved adjustment');
    });
  });
}
