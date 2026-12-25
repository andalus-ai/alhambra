import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:ky_billing_domain/ky_billing_domain.dart';

/// SQLite implementation of the Billing issue transaction.
///
/// The host supplies an already-open database, actor authorizer, invoice
/// numbering policy and clock. This adapter owns no connection lifecycle and
/// dispatches no outbox events. SQLite's BEGIN IMMEDIATE transaction serializes
/// number reservation on this connection and enforces durable uniqueness.
final class BillingSqliteInvoiceIssuer implements BillingInvoiceIssuer {
  BillingSqliteInvoiceIssuer({
    required Database database,
    required BillingInvoiceIssueAuthorizer authorizer,
    required BillingInvoiceNumberFormatter numberFormatter,
    required DateTime Function() clock,
  }) : _database = database,
       _authorizer = authorizer,
       _numberFormatter = numberFormatter,
       _clock = clock;

  final Database _database;
  final BillingInvoiceIssueAuthorizer _authorizer;
  final BillingInvoiceNumberFormatter _numberFormatter;
  final DateTime Function() _clock;

  @override
  Future<BillingInvoiceIssueReceipt> issue({
    required BillingScope scope,
    required BillingInvoiceIssueRequest request,
  }) {
    // Authorize before opening the database transaction. The host authorizer
    // may itself use persistence; calling it from inside this connection's
    // transaction could deadlock the serialized Database operation queue.
    // A retry must not become a way to retrieve an invoice after access was
    // revoked.
    return _authorizeAndIssue(scope: scope, request: request);
  }

  Future<BillingInvoiceIssueReceipt> _authorizeAndIssue({
    required BillingScope scope,
    required BillingInvoiceIssueRequest request,
  }) async {
    await _authorizer.authorizeIssue(scope: scope, request: request);
    return _database.transaction((tx) async {
      final identity = request.identity;
      final existing = await tx.query(
        '''
        SELECT content_fingerprint, fingerprint_algorithm, invoice_id
        FROM billing_issue_idempotency
        WHERE tenant_id = :tenant
          AND legal_entity_id = :entity
          AND source_system = :sourceSystem
          AND source_type = :sourceType
          AND source_id = :sourceId
          AND request_version = :requestVersion
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'sourceSystem': identity.sourceSystem,
          'sourceType': identity.sourceType,
          'sourceId': identity.sourceId,
          'requestVersion': identity.requestVersion,
        },
      );

      if (existing.isNotEmpty) {
        final row = existing.single;
        if (row['fingerprint_algorithm'] != identity.fingerprintAlgorithm ||
            row['content_fingerprint'] != identity.contentFingerprint) {
          throw const BillingInvoiceIssueConflict(
            'idempotency_fingerprint_mismatch',
          );
        }
        final invoiceId = _readString(row['invoice_id'], 'invoice_id');
        if (invoiceId != request.invoiceId) {
          throw const BillingInvoiceIssueConflict(
            'idempotency_invoice_identity_mismatch',
          );
        }
        return _readCommittedReceipt(
          tx,
          scope: scope,
          invoiceId: invoiceId,
          fingerprint: identity.contentFingerprint,
        );
      }

      final collision = await tx.query(
        '''
        SELECT invoice_id FROM billing_invoices
        WHERE tenant_id = :tenant
          AND legal_entity_id = :entity
          AND invoice_id = :invoiceId
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'invoiceId': request.invoiceId,
        },
      );
      if (collision.isNotEmpty) {
        throw const BillingInvoiceIssueConflict('invoice_id_already_exists');
      }

      // BEGIN IMMEDIATE serializes competing writers before this counter read.
      await tx.execute(
        '''
        INSERT INTO billing_numbering_counters(
          tenant_id, legal_entity_id, series_id, period_key, next_value, revision
        ) VALUES (:tenant, :entity, :series, :period, 1, 1)
        ON CONFLICT(tenant_id, legal_entity_id, series_id, period_key) DO NOTHING
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'series': request.numberingSeriesId,
          'period': request.numberingPeriod,
        },
      );
      final counterRows = await tx.query(
        '''
        SELECT next_value FROM billing_numbering_counters
        WHERE tenant_id = :tenant
          AND legal_entity_id = :entity
          AND series_id = :series
          AND period_key = :period
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'series': request.numberingSeriesId,
          'period': request.numberingPeriod,
        },
      );
      if (counterRows.length != 1) {
        throw StateError('Billing numbering counter is missing or ambiguous.');
      }
      final sequence = _readPositiveInt(
        counterRows.single['next_value'],
        'next_value',
      );
      final invoiceNumber = _numberFormatter.format(
        scope: scope,
        seriesId: request.numberingSeriesId,
        period: request.numberingPeriod,
        sequence: sequence,
      );
      if (invoiceNumber.trim().isEmpty) {
        throw StateError('Invoice number formatter returned an empty value.');
      }

      final issuedAt = _clock().toUtc();
      final snapshot = request.snapshotFactory.create(
        invoiceNumber: invoiceNumber,
        issuedAt: issuedAt,
      );
      _validateSnapshot(snapshot, scope, request, invoiceNumber, issuedAt);

      final nowMicros = issuedAt.microsecondsSinceEpoch;
      final snapshotJson = jsonEncode(snapshot.toJson());
      final sourceIdentity = {
        'sourceSystem': identity.sourceSystem,
        'sourceType': identity.sourceType,
        'sourceId': identity.sourceId,
        'requestVersion': identity.requestVersion,
        'fingerprintAlgorithm': identity.fingerprintAlgorithm,
        'contentFingerprint': identity.contentFingerprint,
      };
      final eventId = 'invoice-issued:${request.invoiceId}';
      final auditId = 'invoice-issued:${request.invoiceId}';

      await tx.execute(
        '''
        UPDATE billing_numbering_counters
        SET next_value = next_value + 1, revision = revision + 1
        WHERE tenant_id = :tenant
          AND legal_entity_id = :entity
          AND series_id = :series
          AND period_key = :period
          AND next_value = :sequence
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'series': request.numberingSeriesId,
          'period': request.numberingPeriod,
          'sequence': sequence,
        },
      );

      await tx.execute(
        '''
        INSERT INTO billing_invoices(
          tenant_id, legal_entity_id, invoice_id, lifecycle_code,
          numbering_series_id, numbering_period, issued_number,
          issued_at_micros, created_at_micros
        ) VALUES (
          :tenant, :entity, :invoiceId, 'issued', :series, :period,
          :invoiceNumber, :issuedAt, :createdAt
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'invoiceId': request.invoiceId,
          'series': request.numberingSeriesId,
          'period': request.numberingPeriod,
          'invoiceNumber': invoiceNumber,
          'issuedAt': nowMicros,
          'createdAt': nowMicros,
        },
      );

      await tx.execute(
        '''
        INSERT INTO billing_invoice_snapshots(
          tenant_id, legal_entity_id, invoice_id, snapshot_version,
          payload_schema_version, snapshot_json, content_fingerprint,
          created_at_micros
        ) VALUES (
          :tenant, :entity, :invoiceId, 1, :schemaVersion, :snapshot,
          :fingerprint, :createdAt
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'invoiceId': request.invoiceId,
          'schemaVersion': BillingInvoiceSnapshot.schemaVersion,
          'snapshot': snapshotJson,
          'fingerprint': identity.contentFingerprint,
          'createdAt': nowMicros,
        },
      );

      await tx.execute(
        '''
        INSERT INTO billing_issue_idempotency(
          tenant_id, legal_entity_id, source_system, source_type, source_id,
          request_version, fingerprint_algorithm, content_fingerprint,
          invoice_id, recorded_at_micros
        ) VALUES (
          :tenant, :entity, :sourceSystem, :sourceType, :sourceId,
          :requestVersion, :fingerprintAlgorithm, :fingerprint,
          :invoiceId, :recordedAt
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'sourceSystem': identity.sourceSystem,
          'sourceType': identity.sourceType,
          'sourceId': identity.sourceId,
          'requestVersion': identity.requestVersion,
          'fingerprintAlgorithm': identity.fingerprintAlgorithm,
          'fingerprint': identity.contentFingerprint,
          'invoiceId': request.invoiceId,
          'recordedAt': nowMicros,
        },
      );

      await tx.execute(
        '''
        INSERT INTO billing_audit(
          tenant_id, legal_entity_id, audit_id, invoice_id, actor_id,
          action_code, occurred_at_micros, details_json
        ) VALUES (
          :tenant, :entity, :auditId, :invoiceId, :actorId,
          'invoice.issued', :occurredAt, :details
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'auditId': auditId,
          'invoiceId': request.invoiceId,
          'actorId': scope.actorId,
          'occurredAt': nowMicros,
          'details': jsonEncode({
            'invoiceNumber': invoiceNumber,
            'sourceIdentity': sourceIdentity,
          }),
        },
      );

      await tx.execute(
        '''
        INSERT INTO billing_outbox(
          tenant_id, legal_entity_id, event_id, aggregate_id, event_type,
          event_version, occurred_at_micros, payload_json
        ) VALUES (
          :tenant, :entity, :eventId, :invoiceId, 'billing.invoice.issued',
          1, :occurredAt, :payload
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'eventId': eventId,
          'invoiceId': request.invoiceId,
          'occurredAt': nowMicros,
          'payload': jsonEncode({
            'eventSchemaVersion': 1,
            'invoiceId': request.invoiceId,
            'invoiceNumber': invoiceNumber,
            'snapshotSchemaVersion': BillingInvoiceSnapshot.schemaVersion,
            'snapshot': snapshot.toJson(),
            'sourceIdentity': sourceIdentity,
          }),
        },
      );

      return BillingInvoiceIssueReceipt(snapshot: snapshot, replayed: false);
    });
  }

  Future<BillingInvoiceIssueReceipt> _readCommittedReceipt(
    DatabaseTransaction tx, {
    required BillingScope scope,
    required String invoiceId,
    required String fingerprint,
  }) async {
    final rows = await tx.query(
      '''
      SELECT i.lifecycle_code, s.snapshot_json, s.content_fingerprint,
             s.payload_schema_version
      FROM billing_invoices i
      JOIN billing_invoice_snapshots s
        ON s.tenant_id = i.tenant_id
       AND s.legal_entity_id = i.legal_entity_id
       AND s.invoice_id = i.invoice_id
      WHERE i.tenant_id = :tenant
        AND i.legal_entity_id = :entity
        AND i.invoice_id = :invoiceId
      ORDER BY s.snapshot_version DESC
      LIMIT 1
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'invoiceId': invoiceId,
      },
    );
    if (rows.length != 1 || rows.single['lifecycle_code'] != 'issued') {
      throw StateError('Idempotency record points to a missing or non-issued invoice.');
    }
    final row = rows.single;
    if (row['content_fingerprint'] != fingerprint ||
        row['payload_schema_version'] != BillingInvoiceSnapshot.schemaVersion) {
      throw StateError('Stored invoice snapshot fingerprint or schema is inconsistent.');
    }
    final decoded = jsonDecode(_readString(row['snapshot_json'], 'snapshot_json'));
    if (decoded is! Map) throw const FormatException('Stored invoice snapshot is not an object.');
    final snapshot = BillingInvoiceSnapshot.fromJson(
      Map<String, Object?>.from(decoded),
    );
    if (snapshot.invoiceId != invoiceId ||
        snapshot.tenantId != scope.tenantId ||
        snapshot.legalEntityId != scope.legalEntityId) {
      throw StateError('Stored invoice snapshot scope or identity is inconsistent.');
    }
    return BillingInvoiceIssueReceipt(snapshot: snapshot, replayed: true);
  }

  void _validateSnapshot(
    BillingInvoiceSnapshot snapshot,
    BillingScope scope,
    BillingInvoiceIssueRequest request,
    String invoiceNumber,
    DateTime issuedAt,
  ) {
    if (snapshot.invoiceId != request.invoiceId ||
        snapshot.tenantId != scope.tenantId ||
        snapshot.legalEntityId != scope.legalEntityId ||
        snapshot.invoiceNumber != invoiceNumber ||
        snapshot.issuedAt != issuedAt) {
      throw StateError(
        'Snapshot factory returned invoice identity, scope, number or issue time mismatch.',
      );
    }
  }
}

String _readString(Object? value, String field) {
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Expected non-empty $field.', value);
}

int _readPositiveInt(Object? value, String field) {
  if (value is int && value > 0) return value;
  throw FormatException('Expected positive integer $field.', value);
}
