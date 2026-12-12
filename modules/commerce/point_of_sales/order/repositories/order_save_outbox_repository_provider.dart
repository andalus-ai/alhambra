import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'order_save_outbox_repository.dart';

export 'order_save_outbox_repository.dart';

/// Host override point for legacy encrypted-store integrations.
///
/// This resolver is deliberately not consumed by the POS module's default
/// repository. Only a host-owned persistence adapter should resolve secrets.
final posOrderSaveOutboxEncryptionKeyProvider =
    Provider<POSOrderSaveOutboxEncryptionKeyProvider>((ref) {
      // ignore: deprecated_member_use
      return const LegacyPOSOrderSaveOutboxEncryptionKeyProvider();
    });

/// Host composition point for durable POS outbox persistence.
///
/// A production host MUST override this provider with a durable store before
/// hydrating or mutating the outbox. The default fails closed rather than
/// silently substituting in-memory storage and risking loss of offline sales.
final posOrderSaveOutboxSnapshotStoreProvider =
    Provider<POSOrderSaveOutboxSnapshotStore>((ref) {
      throw StateError(
        'No POS outbox persistence adapter is configured. '
        'Override posOrderSaveOutboxSnapshotStoreProvider with a durable '
        'host-owned implementation before using POS offline order saving.',
      );
    });

final posOrderSaveOutboxRepositoryProvider =
    Provider<POSOrderSaveOutboxRepository>((ref) {
      return POSOrderSaveOutboxRepository(
        store: ref.watch(posOrderSaveOutboxSnapshotStoreProvider),
      );
    });
