import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'finance_snapshot_storage_provider.dart';
import 'local_bank_statement_repository.dart';
import 'bank_statement_repository.dart';

export 'bank_statement_repository.dart';

/// Host-composed repository; storage must be bound to trusted tenant and
/// legal-entity context.
final bankStatementRepositoryProvider = Provider<BankStatementRepository>(
  (ref) {
    final store = ref
        .watch(financeSnapshotStorageProvider)
        .forKey('accounting.bank_statement.snapshot.v1');
    return LocalBankStatementRepository(
      store: store,
    );
  },
);
