import 'dart:convert';

import 'package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart';
import 'package:alhambra_commerce_pos_storage/alhambra_commerce_pos_storage.dart';
import 'package:sembast/sembast.dart';

/// Stores one complete POS outbox snapshot in a single Sembast record.
///
/// Each write first validates/canonicalizes the input as JSON, then replaces
/// the record inside one Sembast transaction. A failed encode or transaction
/// leaves the previous committed record available. The caller owns the
/// [Database] lifecycle and must provide an appropriately protected database.
///
/// This adapter does not encrypt data. Do not use it for production sales or
/// customer data until the host has supplied and verified an encryption layer.
final class SembastPOSOrderSaveOutboxSnapshotStore
    implements POSOrderSaveOutboxSnapshotPresenceStore {
  SembastPOSOrderSaveOutboxSnapshotStore(
    this._database, {
    String storeName = defaultStoreName,
    String recordKey = defaultRecordKey,
  }) : _store = StoreRef<String, Map<String, Object?>>(storeName),
       _recordKey = recordKey {
    if (storeName.trim().isEmpty) {
      throw ArgumentError.value(storeName, 'storeName', 'Must not be empty.');
    }
    if (recordKey.trim().isEmpty) {
      throw ArgumentError.value(recordKey, 'recordKey', 'Must not be empty.');
    }
  }

  static const defaultStoreName = 'pos_order_save_outbox_snapshots';
  static const defaultRecordKey = 'active';

  final Database _database;
  final StoreRef<String, Map<String, Object?>> _store;
  final String _recordKey;

  @override
  Future<Map<String, Object?>?> read() async {
    final value = await _store.record(_recordKey).get(_database);
    if (value == null) return null;
    return Map<String, Object?>.from(value);
  }

  @override
  Future<POSOrderSaveOutboxSnapshotReadResult> inspectSnapshot() async {
    try {
      final value = await _store.record(_recordKey).get(_database);
      if (value == null) {
        return const POSOrderSaveOutboxSnapshotAbsent();
      }
      return POSOrderSaveOutboxSnapshotPresent(
        Map<String, Object?>.from(value),
      );
    } on Object {
      // A failed read, type mismatch or otherwise unreadable record is not
      // evidence of absence. Keep this conservative even for adapter errors.
      return const POSOrderSaveOutboxSnapshotUnknown();
    }
  }

  /// Maps this one snapshot observation into the shared bootstrap evidence
  /// vocabulary. This is only the outboxRecords observation; it does not
  /// inspect any other evidence source or establish an atomic boundary.
  Future<POSOutboxBootstrapEvidenceObservation>
  inspectOutboxRecordsEvidence() async {
    final result = await inspectSnapshot();
    final status = switch (result) {
      POSOrderSaveOutboxSnapshotAbsent() =>
        POSOutboxBootstrapEvidenceStatus.absent,
      POSOrderSaveOutboxSnapshotPresent() =>
        POSOutboxBootstrapEvidenceStatus.present,
      POSOrderSaveOutboxSnapshotUnknown() =>
        POSOutboxBootstrapEvidenceStatus.unknown,
    };
    return POSOutboxBootstrapEvidenceObservation(
      kind: POSOutboxBootstrapEvidenceKind.outboxRecords,
      status: status,
    );
  }

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    // Validate and detach the caller's mutable object graph before opening a
    // transaction. Unsupported values fail before touching the committed row.
    final encoded = jsonEncode(snapshot);
    final decoded = jsonDecode(encoded);
    if (decoded is! Map) {
      throw const FormatException('POS outbox snapshot must encode to a map.');
    }
    final normalized = Map<String, Object?>.from(decoded);

    await _database.transaction((transaction) async {
      await _store.record(_recordKey).put(transaction, normalized);
    });
  }
}
