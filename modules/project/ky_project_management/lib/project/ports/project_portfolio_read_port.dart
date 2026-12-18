import '../models/project_portfolio_record.dart';
import 'project_snapshot_store.dart';

/// A supplied tenant/workspace/principal scope did not match the adapter's trusted context.
final class ProjectPortfolioScopeRejected implements Exception {
  const ProjectPortfolioScopeRejected(this.operation);
  final String operation;
  @override
  String toString() => 'Project portfolio scope rejected ($operation).';
}

/// Host-injected, read-only portfolio query boundary.
///
/// Implementations must derive [scope] from trusted host context and enforce
/// authorization before returning records. Scope is not itself a permission.
abstract interface class ProjectPortfolioReadPort {
  Future<List<ProjectPortfolioRecord>> readPortfolio({
    required ProjectStorageScope scope,
  });

  Future<ProjectPortfolioRecord?> readProject({
    required ProjectStorageScope scope,
    required String projectId,
  });
}

typedef ProjectPortfolioRead = Future<List<ProjectPortfolioRecord>> Function(
  ProjectStorageScope scope,
);
typedef ProjectPortfolioReadOne = Future<ProjectPortfolioRecord?> Function(
  ProjectStorageScope scope,
  String projectId,
);

/// Small adapter for host-owned repositories and remote query services.
final class CallbackProjectPortfolioReadPort
    implements ProjectPortfolioReadPort {
  CallbackProjectPortfolioReadPort({
    required this.read,
    required this.readOne,
  });

  final ProjectPortfolioRead read;
  final ProjectPortfolioReadOne readOne;

  @override
  Future<List<ProjectPortfolioRecord>> readPortfolio({
    required ProjectStorageScope scope,
  }) async {
    final records = await read(scope);
    return List<ProjectPortfolioRecord>.unmodifiable(records);
  }

  @override
  Future<ProjectPortfolioRecord?> readProject({
    required ProjectStorageScope scope,
    required String projectId,
  }) async {
    final normalizedId = projectId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(projectId, 'projectId', 'must not be empty');
    }
    final record = await readOne(scope, normalizedId);
    if (record != null && record.id != normalizedId) {
      throw StateError('Portfolio read adapter returned a different project.');
    }
    return record;
  }
}
