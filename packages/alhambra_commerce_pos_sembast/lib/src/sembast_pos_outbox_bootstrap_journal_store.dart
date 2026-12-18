import 'dart:convert';

import 'package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart';
import 'package:sembast/sembast.dart';

/// Transactional Sembast implementation of the POS bootstrap journal port.
///
/// The caller owns [database] and must keep it open for the lifetime of this
/// adapter. CAS is atomic within this Sembast Database transaction domain. It
/// does not provide cross-process locking, inspect legacy/external storage,
/// issue new-store authorizations, or prove crash/backup durability.
final class SembastPOSOutboxBootstrapJournalStore
    implements POSOutboxBootstrapJournalStore {
  SembastPOSOutboxBootstrapJournalStore(
    this._database, {
    String storeName = defaultStoreName,
  }) : _store = StoreRef<String, Map<String, Object?>>(storeName) {
    if (storeName.trim().isEmpty) {
      throw ArgumentError.value(storeName, 'storeName', 'Must not be empty.');
    }
  }

  static const defaultStoreName = 'pos_outbox_bootstrap_journal';

  final Database _database;
  final StoreRef<String, Map<String, Object?>> _store;

  String _recordKey(POSOutboxBootstrapScope scope) =>
      jsonEncode([scope.tenantId, scope.storeId]);

  @override
  Future<POSOutboxBootstrapJournal?> readJournal(
    POSOutboxBootstrapScope trustedScope,
  ) async {
    final value = await _store.record(_recordKey(trustedScope)).get(_database);
    if (value == null) return null;
    final journal = _decode(value);
    if (journal.scope != trustedScope) {
      throw const FormatException('POS bootstrap journal scope mismatch.');
    }
    return journal;
  }

  @override
  Future<POSOutboxBootstrapJournal> compareAndSetJournal({
    required POSOutboxBootstrapJournal next,
    required int expectedRevision,
  }) {
    if (expectedRevision < -1) {
      throw ArgumentError.value(expectedRevision, 'expectedRevision');
    }
    if (next.revision != expectedRevision + 1) {
      throw ArgumentError(
        'Next journal revision must equal expectedRevision + 1.',
      );
    }

    final record = _store.record(_recordKey(next.scope));
    return _database.transaction((transaction) async {
      final currentValue = await record.get(transaction);
      final current = currentValue == null ? null : _decode(currentValue);
      final actualRevision = current?.revision ?? -1;
      if (actualRevision != expectedRevision) {
        throw StateError('POS bootstrap journal revision conflict.');
      }

      if (current == null) {
        if (next.state != POSOutboxBootstrapState.reservedNew) {
          throw StateError(
            'Initial POS bootstrap journal must reserve a new store.',
          );
        }
      } else {
        _validateContinuation(current: current, next: next);
      }

      await record.put(transaction, _encode(next));
      return next;
    });
  }

  void _validateContinuation({
    required POSOutboxBootstrapJournal current,
    required POSOutboxBootstrapJournal next,
  }) {
    if (current.scope != next.scope ||
        current.storeUuid != next.storeUuid ||
        current.intentId != next.intentId) {
      throw StateError('POS bootstrap journal identity is immutable.');
    }
    if (!canTransitionPOSOutboxBootstrap(
      from: current.state,
      to: next.state,
    )) {
      throw StateError('Invalid POS bootstrap journal state transition.');
    }
    if (current.keyId != null &&
        (next.keyId != current.keyId ||
            next.keyVersion != current.keyVersion)) {
      throw StateError('An established POS bootstrap key reference is immutable.');
    }
    if (current.keyId == null && next.keyId != null &&
        next.state != POSOutboxBootstrapState.keyCreatedPendingCommit &&
        next.state != POSOutboxBootstrapState.ready) {
      throw StateError(
        'A key reference can only be attached after key creation.',
      );
    }
  }

  Map<String, Object?> _encode(POSOutboxBootstrapJournal journal) => {
    'schemaVersion': 1,
    'tenantId': journal.scope.tenantId,
    'storeId': journal.scope.storeId,
    'storeUuid': journal.storeUuid,
    'intentId': journal.intentId,
    'revision': journal.revision,
    'state': journal.state.name,
    'keyId': journal.keyId,
    'keyVersion': journal.keyVersion,
  };

  POSOutboxBootstrapJournal _decode(Map<String, Object?> value) {
    if (value['schemaVersion'] != 1) {
      throw const FormatException('Unsupported POS bootstrap journal schema.');
    }
    final tenantId = value['tenantId'];
    final storeId = value['storeId'];
    final storeUuid = value['storeUuid'];
    final intentId = value['intentId'];
    final revision = value['revision'];
    final stateName = value['state'];
    final keyId = value['keyId'];
    final keyVersion = value['keyVersion'];
    if (tenantId is! String ||
        storeId is! String ||
        storeUuid is! String ||
        intentId is! String ||
        revision is! int ||
        stateName is! String ||
        (keyId != null && keyId is! String) ||
        (keyVersion != null && keyVersion is! int)) {
      throw const FormatException('Malformed POS bootstrap journal record.');
    }

    POSOutboxBootstrapState? state;
    for (final candidate in POSOutboxBootstrapState.values) {
      if (candidate.name == stateName) {
        state = candidate;
        break;
      }
    }
    if (state == null) {
      throw const FormatException('Unknown POS bootstrap journal state.');
    }

    return POSOutboxBootstrapJournal(
      scope: POSOutboxBootstrapScope(
        tenantId: tenantId,
        storeId: storeId,
      ),
      storeUuid: storeUuid,
      intentId: intentId,
      revision: revision,
      state: state,
      keyId: keyId as String?,
      keyVersion: keyVersion as int?,
    );
  }
}
