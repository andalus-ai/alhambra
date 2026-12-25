import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:ky_billing_domain/ky_billing_domain.dart';
import 'package:ky_billing_sqlite/ky_billing_sqlite.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  group('BillingSqliteInvoiceIssuer', () {
    late Sqlite3Database database;
    late _Authorizer authorizer;
    late BillingSqliteInvoiceIssuer issuer;
    late DateTime issuedAt;

    setUp(() async {
      database = Sqlite3Database.memory();
      await database.open();
      await const BillingSqliteMigrator().migrate(database);
      authorizer = _Authorizer();
      issuedAt = DateTime.utc(2026, 12, 25, 1, 0);
      issuer = BillingSqliteInvoiceIssuer(
        database: database,
        authorizer: authorizer,
        numberFormatter: _NumberFormatter(),
        clock: () => issuedAt,
      );
    });

    tearDown(() async => database.close());

    test('commits invoice, immutable snapshot, idempotency, audit and outbox', () async {
      final receipt = await issuer.issue(
        scope: _scope(),
        request: _request(),
      );

      expect(receipt.replayed, isFalse);
      expect(receipt.snapshot.invoiceNumber, 'SER-202612-000001');
      expect(receipt.snapshot.issuedAt, issuedAt);

      expect(
        await _count(database, 'billing_invoices'),
        1,
      );
      expect(await _count(database, 'billing_invoice_snapshots'), 1);
      expect(await _count(database, 'billing_issue_idempotency'), 1);
      expect(await _count(database, 'billing_audit'), 1);
      expect(await _count(database, 'billing_outbox'), 1);

      final counter = await database.query(
        'SELECT next_value, revision FROM billing_numbering_counters '
        'WHERE tenant_id = :tenant AND legal_entity_id = :entity',
        parameters: {'tenant': 'tenant-a', 'entity': 'entity-a'},
      );
      expect(counter.single['next_value'], 2);
      expect(counter.single['revision'], 2);
    });

    test('identical retry replays original snapshot without consuming a number', () async {
      final first = await issuer.issue(scope: _scope(), request: _request());
      final second = await issuer.issue(
        scope: _scope(),
        request: _request(factory: _ThrowingFactory()),
      );

      expect(second.replayed, isTrue);
      expect(second.snapshot.toJson(), first.snapshot.toJson());
      expect(await _count(database, 'billing_invoices'), 1);
      expect(await _count(database, 'billing_audit'), 1);
      expect(await _count(database, 'billing_outbox'), 1);
      final counter = await database.query(
        'SELECT next_value FROM billing_numbering_counters',
      );
      expect(counter.single['next_value'], 2);
    });

    test('changed fingerprint conflicts without writing or consuming a number', () async {
      await issuer.issue(scope: _scope(), request: _request());
      await expectLater(
        issuer.issue(
          scope: _scope(),
          request: _request(fingerprint: 'different'),
        ),
        throwsA(
          isA<BillingInvoiceIssueConflict>().having(
            (error) => error.code,
            'code',
            'idempotency_fingerprint_mismatch',
          ),
        ),
      );
      expect(await _count(database, 'billing_invoices'), 1);
      final counter = await database.query(
        'SELECT next_value FROM billing_numbering_counters',
      );
      expect(counter.single['next_value'], 2);
    });

    test('outbox failure rolls back reserved number and all issue writes', () async {
      await database.execute('''
        CREATE TRIGGER reject_billing_outbox
        BEFORE INSERT ON billing_outbox
        BEGIN
          SELECT RAISE(ABORT, 'injected outbox failure');
        END
      ''');
      await expectLater(
        issuer.issue(scope: _scope(), request: _request()),
        throwsA(isA<Object>()),
      );
      expect(await _count(database, 'billing_numbering_counters'), 0);
      expect(await _count(database, 'billing_invoices'), 0);
      expect(await _count(database, 'billing_issue_idempotency'), 0);
      expect(await _count(database, 'billing_audit'), 0);
      expect(await _count(database, 'billing_outbox'), 0);
    });

    test('same source identity is isolated by tenant and legal entity', () async {
      final first = await issuer.issue(scope: _scope(), request: _request());
      final second = await issuer.issue(
        scope: _scope(tenant: 'tenant-b', entity: 'entity-b'),
        request: _request(invoiceId: 'invoice-a', tenant: 'tenant-b', entity: 'entity-b'),
      );

      expect(first.snapshot.invoiceNumber, 'SER-202612-000001');
      expect(second.snapshot.invoiceNumber, 'SER-202612-000001');
      expect(await _count(database, 'billing_invoices'), 2);
      final rows = await database.query(
        'SELECT tenant_id, legal_entity_id FROM billing_invoices '
        'ORDER BY tenant_id',
      );
      expect(rows.map((row) => row['tenant_id']), ['tenant-a', 'tenant-b']);
      expect(rows.map((row) => row['legal_entity_id']), ['entity-a', 'entity-b']);
    });

    test('authorization denial happens before any database mutation', () async {
      authorizer.deny = true;
      await expectLater(
        issuer.issue(scope: _scope(), request: _request()),
        throwsA(isA<StateError>()),
      );
      expect(await _count(database, 'billing_numbering_counters'), 0);
      expect(await _count(database, 'billing_invoices'), 0);
    });

    test('concurrent identical requests produce one invoice and one replay', () async {
      final receipts = await Future.wait([
        issuer.issue(scope: _scope(), request: _request()),
        issuer.issue(scope: _scope(), request: _request()),
      ]);
      expect(receipts.where((receipt) => !receipt.replayed), hasLength(1));
      expect(receipts.where((receipt) => receipt.replayed), hasLength(1));
      expect(await _count(database, 'billing_invoices'), 1);
      expect(await _count(database, 'billing_outbox'), 1);
    });
  });

  test('schema v1 idempotency rows receive explicit unknown algorithm marker', () async {
    final legacy = Sqlite3Database.memory();
    await legacy.open();
    addTearDown(legacy.close);
    await legacy.execute('''
      CREATE TABLE billing_schema (
        singleton INTEGER PRIMARY KEY CHECK (singleton = 1),
        version INTEGER NOT NULL
      )
    ''');
    await legacy.execute(
      'INSERT INTO billing_schema(singleton, version) VALUES (1, 1)',
    );
    await legacy.execute('''
      CREATE TABLE billing_issue_idempotency (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        source_system TEXT NOT NULL,
        source_type TEXT NOT NULL,
        source_id TEXT NOT NULL,
        request_version INTEGER NOT NULL,
        content_fingerprint TEXT NOT NULL,
        invoice_id TEXT NOT NULL,
        recorded_at_micros INTEGER NOT NULL,
        PRIMARY KEY (
          tenant_id, legal_entity_id, source_system, source_type,
          source_id, request_version
        )
      )
    ''');
    await legacy.execute('''
      INSERT INTO billing_issue_idempotency(
        tenant_id, legal_entity_id, source_system, source_type, source_id,
        request_version, content_fingerprint, invoice_id, recorded_at_micros
      ) VALUES ('tenant-a', 'entity-a', 'commerce', 'order', 'order-a', 1,
                'legacy-fingerprint', 'invoice-a', 1)
    ''');
    await const BillingSqliteMigrator().migrate(legacy);
    final columns = await legacy.query(
      'PRAGMA table_info(billing_issue_idempotency)',
    );
    expect(columns.map((row) => row['name']), contains('fingerprint_algorithm'));
    final oldRows = await legacy.query(
      'SELECT fingerprint_algorithm FROM billing_issue_idempotency',
    );
    expect(oldRows.single['fingerprint_algorithm'], 'legacy-unspecified');
    final marker = await legacy.query(
      'SELECT version FROM billing_schema WHERE singleton = 1',
    );
    expect(marker.single['version'], 2);
  });
}

BillingScope _scope({String tenant = 'tenant-a', String entity = 'entity-a'}) =>
    BillingScope(tenantId: tenant, legalEntityId: entity, actorId: 'actor-a');

BillingInvoiceIssueRequest _request({
  String invoiceId = 'invoice-a',
  String fingerprint = 'sha256:request-a',
  BillingInvoiceSnapshotFactory? factory,
  String tenant = 'tenant-a',
  String entity = 'entity-a',
}) => BillingInvoiceIssueRequest(
  invoiceId: invoiceId,
  numberingSeriesId: 'SER',
  numberingPeriod: '202612',
  identity: BillingInvoiceIssueIdentity(
    sourceSystem: 'commerce',
    sourceType: 'order',
    sourceId: 'order-a',
    requestVersion: 1,
    fingerprintAlgorithm: 'sha-256-canonical-json-v1',
    contentFingerprint: fingerprint,
  ),
  snapshotFactory: factory ?? _SnapshotFactory(
    invoiceId: invoiceId,
    tenantId: tenant,
    legalEntityId: entity,
  ),
);

class _Authorizer implements BillingInvoiceIssueAuthorizer {
  bool deny = false;

  @override
  Future<void> authorizeIssue({
    required BillingScope scope,
    required BillingInvoiceIssueRequest request,
  }) async {
    if (deny) throw StateError('Issue permission denied.');
  }
}

class _NumberFormatter implements BillingInvoiceNumberFormatter {
  @override
  String format({
    required BillingScope scope,
    required String seriesId,
    required String period,
    required int sequence,
  }) => '$seriesId-$period-${sequence.toString().padLeft(6, '0')}';
}

class _SnapshotFactory implements BillingInvoiceSnapshotFactory {
  _SnapshotFactory({
    required this.invoiceId,
    required this.tenantId,
    required this.legalEntityId,
  });

  final String invoiceId;
  final String tenantId;
  final String legalEntityId;

  @override
  BillingInvoiceSnapshot create({
    required String invoiceNumber,
    required DateTime issuedAt,
  }) {
    final currency = CurrencyCode('IDR');
    final ten = Money.fromMajorUnits(currency: currency, units: BigInt.from(10));
    final zero = Money.zero(currency);
    return BillingInvoiceSnapshot(
      invoiceId: invoiceId,
      tenantId: tenantId,
      legalEntityId: legalEntityId,
      invoiceNumber: invoiceNumber,
      issuedAt: issuedAt,
      seller: _party(BillingInvoicePartyRole.seller, 'seller'),
      billTo: _party(BillingInvoicePartyRole.billTo, 'customer'),
      lines: [
        BillingInvoiceLineSnapshot(
          lineId: 'line-a',
          description: 'Service',
          quantity: '1',
          unitPrice: ten,
          subtotal: ten,
          discount: zero,
          tax: zero,
          total: ten,
        ),
      ],
      totals: BillingInvoiceMoneyTotals(
        subtotal: ten,
        discount: zero,
        tax: zero,
        total: ten,
      ),
      roundingPolicyCode: 'exact-no-rounding-v1',
    );
  }
}

class _ThrowingFactory implements BillingInvoiceSnapshotFactory {
  @override
  BillingInvoiceSnapshot create({
    required String invoiceNumber,
    required DateTime issuedAt,
  }) => throw StateError('snapshot construction failed');
}

BillingInvoicePartySnapshot _party(BillingInvoicePartyRole role, String id) =>
    BillingInvoicePartySnapshot(
      role: role,
      partyId: id,
      displayName: id,
      address: BillingInvoiceAddressSnapshot(
        countryCode: 'ID',
        addressLines: ['Jl. Test 1'],
      ),
    );

Future<int> _count(Sqlite3Database database, String table) async {
  final rows = await database.query('SELECT COUNT(*) AS total FROM $table');
  return rows.single['total'] as int;
}
