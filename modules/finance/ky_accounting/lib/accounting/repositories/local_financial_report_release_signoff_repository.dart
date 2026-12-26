import '../accounting_core/ports/finance_snapshot_storage.dart';

import '../models/financial_report_release_signoff.dart';
import 'financial_report_release_signoff_repository.dart';

typedef FinancialReportReleaseSignOffSnapshotStore = FinanceSnapshotStore;

class LocalFinancialReportReleaseSignOffRepository
    extends InMemoryFinancialReportReleaseSignOffRepository
    implements HydratableFinancialReportReleaseSignOffRepository {
  final FinancialReportReleaseSignOffSnapshotStore store;
  Future<void>? _hydrateFuture;
  Future<void>? _persistFuture;
  bool _dirtyDuringHydrate = false;

  LocalFinancialReportReleaseSignOffRepository({
    required this.store,
    super.resolutionsByPeriod,
    super.auditEvents,
  });

  @override
  Future<void> hydrate() {
    return _hydrateFuture ??= _hydrateFromStore();
  }

  @override
  Future<void> persist() {
    return _queuePersist();
  }

  @override
  void upsertResolution({
    required String periodKey,
    required FinancialReportReleaseSignOffResolution resolution,
  }) {
    super.upsertResolution(periodKey: periodKey, resolution: resolution);
    _dirtyDuringHydrate = true;
  }

  @override
  void appendAuditEvent(FinancialReportReleaseSignOffAuditEvent event) {
    super.appendAuditEvent(event);
    _dirtyDuringHydrate = true;
  }

  @override
  void removeResolution({
    required String periodKey,
    required String requirementId,
  }) {
    super.removeResolution(periodKey: periodKey, requirementId: requirementId);
    _dirtyDuringHydrate = true;
  }

  @override
  void clear() {
    super.clear();
    _dirtyDuringHydrate = true;
  }

  Future<void> _hydrateFromStore() async {
    final Map<String, dynamic>? data;
    try {
      data = await store.read();
    } catch (_) {
      rethrow;
    }

    if (data == null) {
      return;
    }

    final FinancialReportReleaseSignOffRepositorySnapshot snapshot;
    try {
      snapshot = FinancialReportReleaseSignOffRepositorySnapshot.fromJson(data);
    } catch (_) {
      rethrow;
    }

    if (_dirtyDuringHydrate) {
      // Preserve the in-memory mutation, but never turn hydration into an
      // implicit write. The caller must explicitly await persist().
      return;
    }

    replaceAll(snapshot.resolutionsByPeriod, auditEvents: snapshot.auditEvents);
  }

  Future<void> _queuePersist() {
    // Capture one complete resolution + audit snapshot at the call boundary.
    // No repository mutation starts persistence implicitly.
    final snapshot = FinancialReportReleaseSignOffRepositorySnapshot(
      resolutionsByPeriod: loadResolutions(),
      auditEvents: loadAuditEvents(),
    ).toJson();
    final pending = _persistFuture?.catchError((_) {}) ?? Future<void>.value();
    return _persistFuture = pending.then((_) => store.write(snapshot));
  }
}

class FinancialReportReleaseSignOffRepositorySnapshot {
  final Map<String, List<FinancialReportReleaseSignOffResolution>>
  resolutionsByPeriod;
  final List<FinancialReportReleaseSignOffAuditEvent> auditEvents;

  const FinancialReportReleaseSignOffRepositorySnapshot({
    required this.resolutionsByPeriod,
    this.auditEvents = const [],
  });

  factory FinancialReportReleaseSignOffRepositorySnapshot.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['schemaVersion'] != 1) {
      throw FormatException('Unsupported FinancialReportReleaseSignOffRepositorySnapshot schemaVersion: ${json['schemaVersion']}');
    }
    final rawPeriods = json['resolutionsByPeriod'];
    if (rawPeriods is! Map) {
      throw const FormatException('FinancialReportReleaseSignOffRepositorySnapshot resolutionsByPeriod must be an object.');
    }
    final resolutionsByPeriod =
        <String, List<FinancialReportReleaseSignOffResolution>>{};
    for (final entry in rawPeriods.entries) {
      if (entry.key is! String || entry.key.toString().trim().isEmpty || entry.value is! List) {
        throw const FormatException('FinancialReportReleaseSignOffRepositorySnapshot period entries must be named arrays.');
      }
      final resolutions = <FinancialReportReleaseSignOffResolution>[];
      for (final rawResolution in entry.value as List) {
        final value = _asJsonMap(rawResolution);
        if (value == null) {
          throw const FormatException('FinancialReportReleaseSignOffRepositorySnapshot resolution entries must be objects.');
        }
        resolutions.add(
          FinancialReportReleaseSignOffResolution.fromJson(value),
        );
      }
      resolutionsByPeriod[entry.key.toString()] = resolutions;
    }

    final rawEvents = json['auditEvents'];
    if (rawEvents is! List) {
      throw const FormatException('FinancialReportReleaseSignOffRepositorySnapshot auditEvents must be an array.');
    }
    final auditEvents = <FinancialReportReleaseSignOffAuditEvent>[];
    for (final rawEvent in rawEvents) {
      final value = _asJsonMap(rawEvent);
      if (value == null) {
        throw const FormatException('FinancialReportReleaseSignOffRepositorySnapshot audit events must be objects.');
      }
      auditEvents.add(
        FinancialReportReleaseSignOffAuditEvent.fromJson(value),
      );
    }

    return FinancialReportReleaseSignOffRepositorySnapshot(
      resolutionsByPeriod: resolutionsByPeriod,
      auditEvents: auditEvents,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': 1,
      'resolutionsByPeriod': resolutionsByPeriod.map(
        (key, value) =>
            MapEntry(key, value.map((item) => item.toJson()).toList()),
      ),
      'auditEvents': auditEvents.map((event) => event.toJson()).toList(),
    };
  }
}

Map<String, dynamic>? _asJsonMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return null;
}
