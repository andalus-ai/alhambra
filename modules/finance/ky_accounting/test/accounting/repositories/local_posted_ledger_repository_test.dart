import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/models/ledger_posting.dart';
import 'package:ky_accounting/accounting/repositories/local_posted_ledger_repository.dart';
import 'package:ky_accounting/ky_accounting.dart';

class _FakeSnapshotStore implements PostedLedgerSnapshotStore {
  _FakeSnapshotStore({this.snapshot, this.readError});

  Map<String, dynamic>? snapshot;
  Object? readError;
  var writeCount = 0;

  @override
  FinanceSnapshotScope get scope => FinanceSnapshotScope(
    tenantId: 'test-tenant',
    legalEntityId: 'test-company',
  );

  @override
  Future<Map<String, dynamic>?> read() async {
    if (readError != null) throw readError!;
    return snapshot;
  }

  @override
  Future<void> write(Map<String, dynamic> value) async {
    writeCount++;
    snapshot = value;
  }
}

LedgerPosting _posting(String id) => LedgerPosting(
  id: id,
  journalId: 'journal-$id',
  entryDate: DateTime.utc(2026, 1, 1),
  postedAt: DateTime.utc(2026, 1, 1, 1),
  reference: 'REF-$id',
  description: 'Test posting',
  source: JournalSource.manualAdjustment,
  lines: [
    LedgerPostingLine(
      id: 'line-$id',
      accountId: '1000',
      accountName: 'Cash',
      side: JournalSide.debit,
      amount: 10,
    ),
  ],
);

void main() {
  group('PostedLedgerRepositorySnapshot', () {
    test('reads the supported version 1 snapshot', () async {
      final posting = _posting('one');
      final repository = LocalPostedLedgerRepository(
        store: _FakeSnapshotStore(
          snapshot: {
            'schemaVersion': 1,
            'postings': [posting.toJson()],
          },
        ),
      );
      await repository.hydrate();
      expect(repository.loadPostings(), hasLength(1));
      expect(repository.loadPostings().single.id, 'one');
    });

    test('rejects an unsupported schema version', () async {
      final repository = LocalPostedLedgerRepository(
        store: _FakeSnapshotStore(
          snapshot: {'schemaVersion': 2, 'postings': []},
        ),
      );
      await expectLater(
        repository.hydrate(),
        throwsA(isA<PostedLedgerSnapshotException>()),
      );
      expect(repository.loadPostings(), isEmpty);
    });

    test('rejects malformed records instead of skipping them', () async {
      final repository = LocalPostedLedgerRepository(
        store: _FakeSnapshotStore(
          snapshot: {
            'schemaVersion': 1,
            'postings': [_posting('valid').toJson(), 'not-an-object'],
          },
        ),
      );
      await expectLater(
        repository.hydrate(),
        throwsA(isA<PostedLedgerSnapshotException>()),
      );
      expect(repository.loadPostings(), isEmpty);
    });

    test('does not partially replace existing postings on corruption', () async {
      final existing = _posting('existing');
      final repository = LocalPostedLedgerRepository(
        store: _FakeSnapshotStore(
          snapshot: {
            'schemaVersion': 1,
            'postings': [_posting('valid').toJson(), 'corrupt'],
          },
        ),
        postings: [existing],
      );
      await expectLater(
        repository.hydrate(),
        throwsA(isA<PostedLedgerSnapshotException>()),
      );
      expect(repository.loadPostings().map((posting) => posting.id), [
        'existing',
      ]);
    });

    test('rejects unknown journal side values', () async {
      final json = _posting('unknown-side').toJson();
      (json['lines'] as List).single['side'] = 'unexpected';
      final repository = LocalPostedLedgerRepository(
        store: _FakeSnapshotStore(
          snapshot: {'schemaVersion': 1, 'postings': [json]},
        ),
      );
      await expectLater(
        repository.hydrate(),
        throwsA(isA<PostedLedgerSnapshotException>()),
      );
      expect(repository.loadPostings(), isEmpty);
    });

    test('rejects unknown journal source values', () async {
      final json = _posting('unknown-source').toJson();
      json['source'] = 'unexpected';
      final repository = LocalPostedLedgerRepository(
        store: _FakeSnapshotStore(
          snapshot: {'schemaVersion': 1, 'postings': [json]},
        ),
      );
      await expectLater(
        repository.hydrate(),
        throwsA(isA<PostedLedgerSnapshotException>()),
      );
      expect(repository.loadPostings(), isEmpty);
    });

    test('surfaces storage read failures', () async {
      final repository = LocalPostedLedgerRepository(
        store: _FakeSnapshotStore(readError: StateError('storage offline')),
      );
      await expectLater(
        repository.hydrate(),
        throwsA(isA<PostedLedgerSnapshotException>()),
      );
    });

    test('does not write an empty snapshot when clear is called', () async {
      final store = _FakeSnapshotStore();
      final repository = LocalPostedLedgerRepository(
        store: store,
        postings: [_posting('existing')],
      );
      expect(() => repository.clear(), throwsUnsupportedError);
      expect(repository.loadPostings(), hasLength(1));
      expect(store.writeCount, 0);
    });
  });
}
