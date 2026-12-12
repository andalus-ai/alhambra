import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project_portfolio_record.dart';
import '../ports/project_portfolio_read_port.dart';
import '../ports/project_snapshot_store.dart';
import '../services/project_portfolio_read_session.dart';

/// Immutable host binding for one authenticated Project read context.
///
/// The host should override this provider once, supplying the port and scope
/// derived from the same authenticated application state. Keeping them in one
/// value prevents a tenant switch from pairing a new scope with an old adapter.
final class ProjectPortfolioReadContext {
  const ProjectPortfolioReadContext({
    required this.port,
    required this.scope,
  });

  final ProjectPortfolioReadPort port;
  final ProjectStorageScope scope;
}

/// Legacy granular adapter provider. Prefer overriding
/// [projectPortfolioReadContextProvider] so port and scope change atomically.
final projectPortfolioReadPortProvider = Provider<ProjectPortfolioReadPort>((
  ref,
) {
  throw StateError(
    'ProjectPortfolioReadPort must be supplied by the host composition root.',
  );
});

/// Legacy granular scope provider. Prefer overriding
/// [projectPortfolioReadContextProvider] so port and scope change atomically.
final projectPortfolioReadScopeProvider = Provider<ProjectStorageScope>((ref) {
  throw StateError(
    'ProjectStorageScope must be supplied by the host composition root.',
  );
});

/// Single atomic composition boundary for the current authenticated context.
///
/// Existing hosts that override the two granular providers remain compatible.
/// New hosts should override this provider directly with a binding built from
/// trusted authentication/session state. Recreate the enclosing ProviderScope
/// (or invalidate this provider and its dependents) on principal, tenant or
/// workspace changes.
final projectPortfolioReadContextProvider =
    Provider<ProjectPortfolioReadContext>((ref) {
      return ProjectPortfolioReadContext(
        port: ref.watch(projectPortfolioReadPortProvider),
        scope: ref.watch(projectPortfolioReadScopeProvider),
      );
    });

/// One read session per immutable host binding.
///
/// The session never derives authorization from the scope. The supplied port
/// remains responsible for enforcing access before returning data.
final projectPortfolioReadSessionProvider =
    Provider<ProjectPortfolioReadSession>((ref) {
      final context = ref.watch(projectPortfolioReadContextProvider);
      return ProjectPortfolioReadSession(
        port: context.port,
        scope: context.scope,
      );
    });

/// Async portfolio snapshot for host-composed UI consumers.
///
/// Refresh by invalidating [projectPortfolioReadSessionProvider]. This creates
/// a new session and causes this provider to load again.
final projectPortfolioRecordsProvider =
    FutureProvider<List<ProjectPortfolioRecord>>((ref) async {
      final session = ref.watch(projectPortfolioReadSessionProvider);
      await session.load();
      return session.state.records;
    });

/// Scoped asynchronous lookup for a single project.
final projectPortfolioRecordProvider =
    FutureProvider.family<ProjectPortfolioRecord?, String>((ref, projectId) {
      return ref
          .watch(projectPortfolioReadSessionProvider)
          .findById(projectId);
    });
