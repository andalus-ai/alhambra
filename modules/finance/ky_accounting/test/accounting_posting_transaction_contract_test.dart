import 'package:flutter_test/flutter_test.dart';

import '../lib/accounting/accounting_core/ports/accounting_posting_transaction.dart';

void main() {
  PostingSourceIdentity source({
    String tenantId = 'tenant-1',
    String companyId = 'company-1',
    String sourceSystem = 'commerce',
    String sourceType = 'invoice',
    String sourceId = 'invoice-42',
    int eventVersion = 1,
  }) => PostingSourceIdentity(
    tenantId: tenantId,
    companyId: companyId,
    sourceSystem: sourceSystem,
    sourceType: sourceType,
    sourceId: sourceId,
    eventVersion: eventVersion,
  );

  test('source identity compares every idempotency scope component', () {
    final first = source();
    final replay = source();
    final otherCompany = source(companyId: 'company-2');
    final nextRevision = source(eventVersion: 2);

    expect(first, replay);
    expect(first.hashCode, replay.hashCode);
    expect(first, isNot(otherCompany));
    expect(first, isNot(nextRevision));
  });

  test('source identity rejects incomplete scope', () {
    expect(
      () => source(tenantId: '  '),
      throwsArgumentError,
    );
    expect(
      () => source(eventVersion: 0),
      throwsArgumentError,
    );
  });

  test('idempotency record requires fingerprint and posting identity', () {
    expect(
      () => PostingIdempotencyRecord(
        source: source(),
        contentFingerprint: ' ',
        postingId: 'posting-1',
        recordedAt: DateTime.utc(2026, 12, 13),
      ),
      throwsArgumentError,
    );
    expect(
      () => PostingIdempotencyRecord(
        source: source(),
        contentFingerprint: 'sha256:abc',
        postingId: ' ',
        recordedAt: DateTime.utc(2026, 12, 13),
      ),
      throwsArgumentError,
    );
  });

  test('audit and outbox records require durable identities', () {
    expect(
      () => AccountingPostingAuditRecord(
        id: 'audit-1',
        source: source(),
        postingId: 'posting-1',
        actorId: ' ',
        action: 'posted',
        occurredAt: DateTime.utc(2026, 12, 13),
      ),
      throwsArgumentError,
    );
    expect(
      () => AccountingPostingOutboxMessage(
        eventId: 'event-1',
        aggregateId: 'posting-1',
        eventType: 'accounting.posted.v1',
        occurredAt: DateTime.utc(2026, 12, 13),
        payloadJson: ' ',
      ),
      throwsArgumentError,
    );
  });
}
