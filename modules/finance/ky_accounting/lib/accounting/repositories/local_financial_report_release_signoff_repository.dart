import 'dart:async';
import '../../accounting_core/ports/finance_snapshot_storage.dart';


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
    unawaited(_queuePersist());
  }

  @override
  void appendAuditEvent(FinancialReportReleaseSignOffAuditEvent event) {
    super.appendAuditEvent(event);
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
  }

  @override
  void removeResolution({
    required String periodKey,
    required String requirementId,
  }) {
    super.removeResolution(periodKey: periodKey, requirementId: requirementId);
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
  }

  @override
  void clear() {
    super.clear();
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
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
      await _queuePersist();
      return;
    }

    replaceAll(snapshot.resolutionsByPeriod, auditEvents: snapshot.auditEvents);
  }

  Future<void> _queuePersist() {
    final pending = _persistFuture?.catchError((_) {}) ?? Future<void>.value();
    return _persistFuture = pending.then((_) {
      return store.write(
        FinancialReportReleaseSignOffRepositorySnapshot(
          resolutionsByPeriod: loadResolutions(),
          auditEvents: loadAuditEvents(),
        ).toJson(),
      );
    });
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
    final resolutionsByPeriod =
        <String, List<FinancialReportReleaseSignOffResolution>>{};
    final rawPeriods = json['resolutionsByPeriod'];
    if (rawPeriods is Map) {
      for (final entry in rawPeriods.entries) {
        final resolutions = <FinancialReportReleaseSignOffResolution>[];
        final rawResolutions = entry.value;
        if (rawResolutions is Iterable) {
          for (final rawResolution in rawResolutions) {
            final value = _asJsonMap(rawResolution);
            if (value != null) {
              resolutions.add(
                FinancialReportReleaseSignOffResolution.fromJson(value),
              );
            }
          }
        }
        resolutionsByPeriod[entry.key.toString()] = resolutions;
      }
    }

    final auditEvents = <FinancialReportReleaseSignOffAuditEvent>[];
    final rawEvents = json['auditEvents'];
    if (rawEvents is Iterable) {
      for (final rawEvent in rawEvents) {
        final value = _asJsonMap(rawEvent);
        if (value != null) {
          auditEvents.add(
            FinancialReportReleaseSignOffAuditEvent.fromJson(value),
          );
        }
      }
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
