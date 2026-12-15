import 'dart:async';

import '../accounting_core/models/ledger_posting.dart';
import '../accounting_core/ports/finance_snapshot_storage.dart';
import 'posted_ledger_repository.dart';

/// Host-injected persistence port for the legacy local posted-ledger snapshot.
///
/// Implementations must be bound to trusted tenant and legal-entity scope.
/// Do not back this authoritative ledger surface with a global preference key
/// or a generic non-transactional LocalStore. The legacy Kaysir reader belongs
/// in a host integration package and must preserve its historical key/payload.
abstract class PostedLedgerSnapshotStore {
  FinanceSnapshotScope get scope;

  Future<Map<String, dynamic>?> read();

  Future<void> write(Map<String, dynamic> snapshot);
}

/// Raised when a persisted ledger snapshot cannot be safely loaded.
class PostedLedgerSnapshotException implements Exception {
  const PostedLedgerSnapshotException({
    required this.message,
    required this.cause,
  });

  final String message;
  final Object cause;

  @override
  String toString() => 'PostedLedgerSnapshotException: $message ($cause)';
}

class LocalPostedLedgerRepository extends InMemoryPostedLedgerRepository
    implements HydratablePostedLedgerRepository {
  final PostedLedgerSnapshotStore store;
  Future<void>? _hydrateFuture;
  Future<void>? _persistFuture;
  bool _dirtyDuringHydrate = false;

  LocalPostedLedgerRepository({required this.store, super.postings});

  @override
  Future<void> hydrate() {
    return _hydrateFuture ??= _hydrateFromStore();
  }

  @override
  Future<void> persist() {
    return _queuePersist();
  }

  @override
  void appendPosting(LedgerPosting posting) {
    super.appendPosting(posting);
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
  }

  /// Posted financial history is append-only.
  ///
  /// Use reversal or adjustment postings to correct history. Demo/reset
  /// behavior belongs in a separate in-memory repository, never this adapter.
  @override
  void clear() {
    throw UnsupportedError(
      'Posted ledger history is append-only; use a reversal or adjustment posting.',
    );
  }

  Future<void> _hydrateFromStore() async {
    final Map<String, dynamic>? data;
    try {
      data = await store.read();
    } catch (error) {
      throw PostedLedgerSnapshotException(
        message: 'Unable to read the posted-ledger snapshot.',
        cause: error,
      );
    }

    if (data == null) {
      return;
    }

    final PostedLedgerRepositorySnapshot snapshot;
    try {
      snapshot = PostedLedgerRepositorySnapshot.fromJson(data);
    } catch (error) {
      throw PostedLedgerSnapshotException(
        message: 'The posted-ledger snapshot is corrupt or unsupported.',
        cause: error,
      );
    }

    // Do not overwrite local changes made while the initial read was pending.
    if (_dirtyDuringHydrate) {
      await _queuePersist();
      return;
    }

    replaceAll(snapshot.postings);
  }

  Future<void> _queuePersist() {
    final pending = _persistFuture?.catchError((_) {}) ?? Future<void>.value();
    return _persistFuture = pending.then((_) {
      return store.write(
        PostedLedgerRepositorySnapshot(postings: loadPostings()).toJson(),
      );
    });
  }
}

/// Strict, version-aware reader for the current legacy snapshot format.
///
/// Version 1 is retained for compatibility. Unknown versions and malformed
/// records are rejected as a whole; individual postings are never skipped.
class PostedLedgerRepositorySnapshot {
  final List<LedgerPosting> postings;

  const PostedLedgerRepositorySnapshot({required this.postings});

  factory PostedLedgerRepositorySnapshot.fromJson(Map<String, dynamic> json) {
    final schemaVersion = json['schemaVersion'];
    if (schemaVersion != 1) {
      throw FormatException(
        'Unsupported posted-ledger snapshot schemaVersion: $schemaVersion',
      );
    }

    final rawPostings = json['postings'];
    if (rawPostings is! List) {
      throw const FormatException(
        'Posted-ledger snapshot postings must be a list.',
      );
    }

    final postings = <LedgerPosting>[];
    for (var index = 0; index < rawPostings.length; index++) {
      final rawPosting = rawPostings[index];
      if (rawPosting is! Map) {
        throw FormatException(
          'Posted-ledger snapshot posting at index $index is not an object.',
        );
      }

      try {
        postings.add(
          LedgerPosting.fromJson(Map<String, dynamic>.from(rawPosting)),
        );
      } catch (error) {
        throw FormatException(
          'Invalid posted-ledger record at index $index: $error',
        );
      }
    }

    return PostedLedgerRepositorySnapshot(postings: postings);
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': 1,
      'postings': postings.map((posting) => posting.toJson()).toList(),
    };
  }
}
