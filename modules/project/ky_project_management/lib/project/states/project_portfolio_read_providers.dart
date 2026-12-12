import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project_portfolio_record.dart';
import '../ports/project_portfolio_read_port.dart';
import '../ports/project_snapshot_store.dart';
import '../services/project_portfolio_read_session.dart';

/// Host-owned adapter for the current authenticated principal's portfolio.
///
/// The default deliberately fails closed. Product hosts must override this
/// provider with an adapter that enforces authorization server-side or in the
/// owning application service.
final projectPortfolioReadPortProvider = Provider<ProjectPortfolioReadPort>((
  ref,
) {
  throw StateError(
    'ProjectPortfolioReadPort must be supplied by the host composition root.',
  );
});

/// Trusted scope supplied by the authenticated host, never from route input.
final projectPortfolioReadScopeProvider = Provider<ProjectStorageScope>((ref) {
  throw StateError(
    'ProjectStorageScope must be supplied by the host composition root.',
  );
});

/// One read session per provider scope/adapter combination.
///
/// Riverpod recreates this provider when either host dependency is overridden
/// or invalidated. Hosts must invalidate it when the authenticated scope
/// changes; do not reuse cached state across principals or workspaces.
final projectPortfolioReadSessionProvider =
    Provider<ProjectPortfolioReadSession>((ref) {
      return ProjectPortfolioReadSession(
        port: ref.watch(projectPortfolioReadPortProvider),
        scope: ref.watch(projectPortfolioReadScopeProvider),
      );
    });

/// Async portfolio snapshot for new host-composed UI consumers.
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
