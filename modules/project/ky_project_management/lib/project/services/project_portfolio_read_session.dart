import '../models/project_portfolio_record.dart';
import '../ports/project_portfolio_read_port.dart';
import '../ports/project_snapshot_store.dart';

/// Lifecycle of a host-composed portfolio read session.
enum ProjectPortfolioReadStatus { idle, loading, loaded, failed }

/// Immutable state exposed by [ProjectPortfolioReadSession].
final class ProjectPortfolioReadState {
  ProjectPortfolioReadState({
    required this.status,
    Iterable<ProjectPortfolioRecord> records = const [],
    this.error,
    this.stackTrace,
  }) : records = List<ProjectPortfolioRecord>.unmodifiable(records);

  final ProjectPortfolioReadStatus status;
  final List<ProjectPortfolioRecord> records;
  final Object? error;
  final StackTrace? stackTrace;

  bool get isLoading => status == ProjectPortfolioReadStatus.loading;
  bool get hasLoaded => status == ProjectPortfolioReadStatus.loaded;
  bool get hasError => status == ProjectPortfolioReadStatus.failed;

  ProjectPortfolioRecord? recordById(String projectId) {
    final id = projectId.trim();
    if (id.isEmpty) return null;
    for (final record in records) {
      if (record.id == id) return record;
    }
    return null;
  }
}

/// Coordinates portfolio reads for one trusted host scope.
///
/// The session is deliberately independent of Riverpod, Flutter, persistence
/// and routing. A host creates it with its own [ProjectPortfolioReadPort] and
/// trusted [ProjectStorageScope], then owns its lifecycle in its composition
/// root. Scope is partition metadata, not an authorization grant.
final class ProjectPortfolioReadSession {
  ProjectPortfolioReadSession({
    required ProjectPortfolioReadPort port,
    required ProjectStorageScope scope,
  }) : _port = port,
       _scope = scope;

  final ProjectPortfolioReadPort _port;
  final ProjectStorageScope _scope;

  ProjectPortfolioReadState _state = ProjectPortfolioReadState(
    status: ProjectPortfolioReadStatus.idle,
  );
  Future<void>? _inFlight;
  int _generation = 0;

  ProjectPortfolioReadState get state => _state;

  /// Loads once, coalescing concurrent initial reads.
  ///
  /// Set [force] to fetch again. A failed refresh retains the last successful
  /// records while exposing the failure through [state].
  Future<void> load({bool force = false}) {
    if (!force && _state.hasLoaded) return Future<void>.value();
    if (!force && _inFlight != null) return _inFlight!;
    return _loadLatest();
  }

  /// Forces a fresh read, even if another request is currently running.
  Future<void> refresh() => load(force: true);

  /// Reads one record using this session's exact host scope.
  Future<ProjectPortfolioRecord?> findById(String projectId) async {
    final id = projectId.trim();
    if (id.isEmpty) {
      throw ArgumentError.value(projectId, 'projectId', 'must not be empty');
    }
    final record = await _port.readProject(scope: _scope, projectId: id);
    if (record != null && record.id != id) {
      throw StateError('Portfolio read adapter returned a different project.');
    }
    return record;
  }

  Future<void> _loadLatest() {
    final generation = ++_generation;
    final previousRecords = _state.records;
    _state = ProjectPortfolioReadState(
      status: ProjectPortfolioReadStatus.loading,
      records: previousRecords,
    );

    final operation = _performRead(generation);
    _inFlight = operation;
    return operation;
  }

  Future<void> _performRead(int generation) async {
    try {
      final records = await _port.readPortfolio(scope: _scope);
      if (generation == _generation) {
        _state = ProjectPortfolioReadState(
          status: ProjectPortfolioReadStatus.loaded,
          records: records,
        );
      }
    } catch (error, stackTrace) {
      if (generation == _generation) {
        _state = ProjectPortfolioReadState(
          status: ProjectPortfolioReadStatus.failed,
          records: _state.records,
          error: error,
          stackTrace: stackTrace,
        );
      }
      rethrow;
    } finally {
      if (generation == _generation) _inFlight = null;
    }
  }
}
