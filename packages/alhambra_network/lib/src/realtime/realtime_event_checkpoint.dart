import 'dart:async';

import 'protocol_message.dart';

/// Durable position for one subscription's ordered event stream.
///
/// [sequence] is a server-issued, monotonically increasing integer scoped to
/// one subscription. [cursor] is an optional opaque resume token. Neither is
/// an authorization credential.
final class RealtimeSubscriptionCheckpoint {
  RealtimeSubscriptionCheckpoint({
    required this.subscriptionId,
    required this.sequence,
    this.cursor,
  }) {
    if (subscriptionId.trim().isEmpty) {
      throw ArgumentError.value(subscriptionId, 'subscriptionId');
    }
    if (sequence < 0) {
      throw ArgumentError.value(sequence, 'sequence');
    }
    if (cursor != null && cursor!.isEmpty) {
      throw ArgumentError.value(cursor, 'cursor');
    }
  }

  final String subscriptionId;
  final int sequence;
  final String? cursor;
}

/// Persistence boundary for committed subscription positions.
///
/// Implementations must atomically replace the checkpoint for a subscription.
/// The application owns transactionality between its business side effects and
/// checkpoint persistence; this interface cannot provide that transaction.
abstract interface class RealtimeSubscriptionCheckpointStore {
  Future<RealtimeSubscriptionCheckpoint?> load(String subscriptionId);

  Future<void> save(RealtimeSubscriptionCheckpoint checkpoint);
}

enum RealtimeEventDisposition {
  inOrder,
  duplicate,
  gap,
}

/// Result of classifying one server event against the last committed position.
///
/// A gap event is surfaced to the consumer but cannot be committed through
/// [commit]. After backfill or authoritative snapshot reconciliation, call
/// [commitAfterGapRecovery] explicitly.
final class RealtimeEventDecision {
  const RealtimeEventDecision._({
    required this.disposition,
    required this.subscriptionId,
    required this.sequence,
    required this.cursor,
    required this.message,
    required this.expectedSequence,
    required Future<void> Function(bool recoveredGap) commit,
  }) : _commit = commit;
  });

  final RealtimeEventDisposition disposition;
  final String subscriptionId;
  final int sequence;
  final String? cursor;
  final RealtimeMessage message;
  final int? expectedSequence;
  final Future<void> Function(bool recoveredGap) _commit;

  bool get isDuplicate =>
      disposition == RealtimeEventDisposition.duplicate;

  /// Persists this event only when it is the next contiguous sequence.
  Future<void> commit() {
    if (disposition == RealtimeEventDisposition.duplicate) {
      return Future<void>.value();
    }
    if (disposition == RealtimeEventDisposition.gap) {
      throw StateError(
        'A sequence gap must be reconciled before its checkpoint can advance.',
      );
    }
    return _commit(false);
  }

  /// Advances past a detected gap only after the caller has reconciled it
  /// using server backfill or an authoritative domain snapshot.
  Future<void> commitAfterGapRecovery() {
    if (disposition != RealtimeEventDisposition.gap) {
      throw StateError('This event does not represent a sequence gap.');
    }
    return _commit(true);
  }
}

/// Per-subscription duplicate detection, gap detection and explicit commits.
///
/// This is deliberately separate from transport receipt. Receiving or
/// classifying an event never writes a checkpoint. A consumer must finish its
/// processing and call the returned decision's commit method.
final class RealtimeEventCheckpointTracker {
  RealtimeEventCheckpointTracker({
    required RealtimeSubscriptionCheckpointStore store,
  }) : _store = store;

  final RealtimeSubscriptionCheckpointStore _store;
  final Map<String, RealtimeSubscriptionCheckpoint?> _checkpoints = {};
  final Set<String> _loaded = {};
  final Map<String, Future<void>> _tails = {};
  bool _disposed = false;

  Future<RealtimeEventDecision> classify({
    required String subscriptionId,
    required RealtimeMessage message,
  }) async {
    _ensureActive();
    if (subscriptionId.trim().isEmpty) {
      throw ArgumentError.value(subscriptionId, 'subscriptionId');
    }
    if (message.kind != 'realtime.subscription.event') {
      throw ArgumentError.value(message.kind, 'message.kind',
          'Expected a subscription event.');
    }
    final eventSubscriptionId = message.payload?['subscription_id'];
    if (eventSubscriptionId != subscriptionId) {
      throw const FormatException(
        'Subscription event does not match the supplied subscription id.',
      );
    }
    final sequence = message.sequence;
    if (sequence is! int || sequence < 0) {
      throw const FormatException(
        'Subscription events require a non-negative integer sequence.',
      );
    }
    final rawCursor = message.payload?['cursor'];
    if (rawCursor != null && (rawCursor is! String || rawCursor.isEmpty)) {
      throw const FormatException(
        'Subscription event cursor must be a non-empty string when present.',
      );
    }

    await _serialize(subscriptionId, () async {
      if (!_loaded.contains(subscriptionId)) {
        final loaded = await _store.load(subscriptionId);
        _ensureActive();
        _checkpoints[subscriptionId] = loaded;
        _loaded.add(subscriptionId);
      }
    });

    final checkpoint = _checkpoints[subscriptionId];
    final expected = checkpoint == null ? null : checkpoint.sequence + 1;
    final disposition = checkpoint != null && sequence <= checkpoint.sequence
        ? RealtimeEventDisposition.duplicate
        : expected != null && sequence > expected
            ? RealtimeEventDisposition.gap
            : RealtimeEventDisposition.inOrder;

    return RealtimeEventDecision._(
      disposition: disposition,
      subscriptionId: subscriptionId,
      sequence: sequence,
      cursor: rawCursor as String?,
      message: message,
      expectedSequence: expected,
      _commit: (recoveredGap) => _serialize(subscriptionId, () async {
        _ensureActive();
        final current = _checkpoints[subscriptionId];
        if (current != checkpoint) {
          throw StateError(
            'Checkpoint changed after this event was classified; classify again.',
          );
        }
        if (disposition == RealtimeEventDisposition.gap && !recoveredGap) {
          throw StateError('Gap recovery is required before committing.');
        }
        if (disposition == RealtimeEventDisposition.inOrder &&
            expected != null &&
            sequence != expected) {
          throw StateError('Event is no longer the next contiguous sequence.');
        }
        if (current != null && sequence <= current.sequence) {
          throw StateError('A stale event cannot advance the checkpoint.');
        }
        final next = RealtimeSubscriptionCheckpoint(
          subscriptionId: subscriptionId,
          sequence: sequence,
          cursor: rawCursor as String?,
        );
        await _store.save(next);
        _checkpoints[subscriptionId] = next;
      }),
    );
  }

  Future<RealtimeSubscriptionCheckpoint?> checkpointFor(
    String subscriptionId,
  ) async {
    _ensureActive();
    await _serialize(subscriptionId, () async {
      if (!_loaded.contains(subscriptionId)) {
        final loaded = await _store.load(subscriptionId);
        _ensureActive();
        _checkpoints[subscriptionId] = loaded;
        _loaded.add(subscriptionId);
      }
    });
    return _checkpoints[subscriptionId];
  }

  Future<void> _serialize(
    String key,
    Future<void> Function() operation,
  ) async {
    final previous = _tails[key] ?? Future<void>.value();
    final result = previous.then((_) => operation());
    _tails[key] = result.catchError((Object _) {});
    await result;
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('RealtimeEventCheckpointTracker has been disposed.');
    }
  }

  void dispose() {
    _disposed = true;
    _checkpoints.clear();
    _loaded.clear();
    _tails.clear();
  }
}
