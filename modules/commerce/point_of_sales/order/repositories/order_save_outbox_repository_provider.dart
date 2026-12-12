import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'order_save_outbox_repository.dart';

export 'order_save_outbox_repository.dart';

/// Host override point for POS outbox encryption.
///
/// Production hosts should override this with a resolver backed by their
/// platform secure-storage implementation. The legacy default exists only to
/// keep existing LocalDB installations readable until a verified re-key
/// migration is available.
final posOrderSaveOutboxEncryptionKeyProvider =
    Provider<POSOrderSaveOutboxEncryptionKeyProvider>((ref) {
      // ignore: deprecated_member_use
      // Transitional default retained until existing LocalDB data is re-keyed.
      return const LegacyPOSOrderSaveOutboxEncryptionKeyProvider();
    });

final posOrderSaveOutboxRepositoryProvider =
    Provider<POSOrderSaveOutboxRepository>((ref) {
      return POSOrderSaveOutboxRepository(
        store: LocalDbPOSOrderSaveOutboxSnapshotStore(
          keyProvider: ref.watch(posOrderSaveOutboxEncryptionKeyProvider),
        ),
      );
    });
