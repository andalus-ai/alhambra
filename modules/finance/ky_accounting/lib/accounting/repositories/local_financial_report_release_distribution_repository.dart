import '../accounting_core/ports/finance_snapshot_storage.dart';

import '../models/financial_report_release_distribution.dart';
import 'financial_report_release_distribution_repository.dart';

typedef FinancialReportReleaseDistributionSnapshotStore = FinanceSnapshotStore;

class LocalFinancialReportReleaseDistributionRepository
    extends InMemoryFinancialReportReleaseDistributionRepository
    implements HydratableFinancialReportReleaseDistributionRepository {
  final FinancialReportReleaseDistributionSnapshotStore store;
  Future<void>? _hydrateFuture;
  Future<void>? _persistFuture;
  bool _dirtyDuringHydrate = false;

  LocalFinancialReportReleaseDistributionRepository({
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
    required FinancialReportReleaseDistributionResolution resolution,
  }) {
    super.upsertResolution(periodKey: periodKey, resolution: resolution);
    _dirtyDuringHydrate = true;
  }

  @override
  void appendAuditEvent(FinancialReportReleaseDistributionAuditEvent event) {
    super.appendAuditEvent(event);
    _dirtyDuringHydrate = true;
  }

  @override
  void removeResolution({
    required String periodKey,
    required String recipientId,
  }) {
    super.removeResolution(periodKey: periodKey, recipientId: recipientId);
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

    final FinancialReportReleaseDistributionRepositorySnapshot snapshot;
    try {
      snapshot = FinancialReportReleaseDistributionRepositorySnapshot.fromJson(
        data,
      );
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
    final snapshot = FinancialReportReleaseDistributionRepositorySnapshot(
      resolutionsByPeriod: loadResolutions(),
      auditEvents: loadAuditEvents(),
    ).toJson();
    final pending = _persistFuture?.catchError((_) {}) ?? Future<void>.value();
    return _persistFuture = pending.then((_) => store.write(snapshot));
  }
}

class FinancialReportReleaseDistributionRepositorySnapshot {
  final Map<String, List<FinancialReportReleaseDistributionResolution>>
  resolutionsByPeriod;
  final List<FinancialReportReleaseDistributionAuditEvent> auditEvents;

  const FinancialReportReleaseDistributionRepositorySnapshot({
    required this.resolutionsByPeriod,
    this.auditEvents = const [],
  });

  factory FinancialReportReleaseDistributionRepositorySnapshot.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['schemaVersion'] != 1) {
      throw FormatException('Unsupported FinancialReportReleaseDistributionRepositorySnapshot schemaVersion: ${json['schemaVersion']}');
    }
    final rawPeriods = json['resolutionsByPeriod'];
    if (rawPeriods is! Map) {
      throw const FormatException('FinancialReportReleaseDistributionRepositorySnapshot resolutionsByPeriod must be an object.');
    }
    final resolutionsByPeriod =
        <String, List<FinancialReportReleaseDistributionResolution>>{};
    for (final entry in rawPeriods.entries) {
      if (entry.key is! String || entry.key.toString().trim().isEmpty || entry.value is! List) {
        throw const FormatException('FinancialReportReleaseDistributionRepositorySnapshot period entries must be named arrays.');
      }
      final resolutions = <FinancialReportReleaseDistributionResolution>[];
      for (final rawResolution in entry.value as List) {
        final value = _asJsonMap(rawResolution);
        if (value == null) {
          throw const FormatException('FinancialReportReleaseDistributionRepositorySnapshot resolution entries must be objects.');
        }
        resolutions.add(
          FinancialReportReleaseDistributionResolution.fromJson(value),
        );
      }
      resolutionsByPeriod[entry.key.toString()] = resolutions;
    }

    final rawEvents = json['auditEvents'];
    if (rawEvents is! List) {
      throw const FormatException('FinancialReportReleaseDistributionRepositorySnapshot auditEvents must be an array.');
    }
    final auditEvents = <FinancialReportReleaseDistributionAuditEvent>[];
    for (final rawEvent in rawEvents) {
      final value = _asJsonMap(rawEvent);
      if (value == null) {
        throw const FormatException('FinancialReportReleaseDistributionRepositorySnapshot audit events must be objects.');
      }
      auditEvents.add(
        FinancialReportReleaseDistributionAuditEvent.fromJson(value),
      );
    }

    return FinancialReportReleaseDistributionRepositorySnapshot(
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
