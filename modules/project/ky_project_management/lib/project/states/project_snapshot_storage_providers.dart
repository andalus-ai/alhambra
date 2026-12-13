import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/project_portfolio_legacy_storage_context.dart';

/// Optional atomic binding for the four legacy Project snapshot repositories.
///
/// Hosts should override this with a context created from the authenticated
/// tenant/workspace/principal session. The null default deliberately preserves
/// the existing LocalDB behavior for legacy single-user hosts; it is not a
/// tenant-safe production configuration.
final projectSnapshotStorageContextProvider =
    Provider<ProjectPortfolioLegacyStorageContext?>((ref) => null);
