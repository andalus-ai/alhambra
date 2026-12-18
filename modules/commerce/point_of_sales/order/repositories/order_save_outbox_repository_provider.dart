import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import '../utils/order_save_outbox_error_copy.dart';
import 'order_save_outbox_repository.dart';

export 'order_save_outbox_repository.dart';
export 'secure_store_pos_outbox_key_provider.dart';

/// Host override point for legacy encrypted-store integrations.
///
/// The historical resolver remains available only for an explicitly approved
/// migration adapter. The POS module never selects a hard-coded key by default.
final posOrderSaveOutboxEncryptionKeyProvider =
    Provider<POSOrderSaveOutboxEncryptionKeyProvider>((ref) {
      throw StateError(
        'No POS outbox encryption-key resolver is configured. '
        'Override posOrderSaveOutboxEncryptionKeyProvider with a host-managed '
        'secure resolver before constructing an encrypted persistence adapter.',
      );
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
        codec: const POSOrderSaveOutboxCodec(
          errorMessagePolicy: KaysirPOSOrderSaveErrorMessagePolicy(),
        ),
      );
    });
