import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/project_portfolio_legacy_storage_context.dart';

/// Required atomic binding for all four legacy Project snapshot repositories.
///
/// A host must override this with a context created from the authenticated
/// tenant/workspace/principal session before mounting legacy Project providers.
/// There is deliberately no implicit LocalDB, in-memory or demo fallback.
final projectSnapshotStorageContextProvider =
    Provider<ProjectPortfolioLegacyStorageContext>((ref) {
      throw StateError(
        'Project snapshot storage is not configured. Override '
        'projectSnapshotStorageContextProvider from the authenticated host.',
      );
    });
