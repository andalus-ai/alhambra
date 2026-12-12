import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project_portfolio_record.dart';
import '../ports/project_portfolio_read_port.dart';
import '../ports/project_snapshot_store.dart';
import '../services/project_portfolio_read_session.dart';

/// Immutable host binding for one authenticated Project read context.
///
/// Construct the port and scope from the same trusted host session. A scope
/// partitions reads; it is not an authorization grant.
final class ProjectPortfolioReadContext {
  const ProjectPortfolioReadContext({
    required this.port,
    required this.scope,
  });

  final ProjectPortfolioReadPort port;
  final ProjectStorageScope scope;
}

/// Legacy granular adapter provider. Prefer the atomic context provider.
final projectPortfolioReadPortProvider = Provider<ProjectPortfolioReadPort>((
  ref,
) {
  throw StateError(
    'ProjectPortfolioReadPort must be supplied by the host composition root.',
  );
});

/// Legacy granular scope provider. Prefer the atomic context provider.
final projectPortfolioReadScopeProvider = Provider<ProjectStorageScope>((ref) {
  throw StateError(
    'ProjectStorageScope must be supplied by the host composition root.',
  );
});

/// Single atomic composition boundary for the current authenticated context.
///
/// Existing hosts overriding the two granular providers remain compatible.
/// New hosts should override this provider once per authenticated session.
final projectPortfolioReadContextProvider =
    Provider<ProjectPortfolioReadContext>((ref) {
      return ProjectPortfolioReadContext(
        port: ref.watch(projectPortfolioReadPortProvider),
        scope: ref.watch(projectPortfolioReadScopeProvider),
      );
    });

/// One read session per host binding.
final projectPortfolioReadSessionProvider =
    Provider<ProjectPortfolioReadSession>((ref) {
      final context = ref.watch(projectPortfolioReadContextProvider);
      return ProjectPortfolioReadSession(
        port: context.port,
        scope: context.scope,
      );
    });

/// Async portfolio snapshot for host-composed UI consumers.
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
