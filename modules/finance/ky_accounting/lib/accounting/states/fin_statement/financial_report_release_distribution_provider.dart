import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../models/financial_report_release_control.dart';
import '../../models/financial_report_release_distribution.dart';
import '../../repositories/financial_report_release_distribution_repository_provider.dart';
import '../../services/financial_report_release_control_service.dart';
import '../../services/financial_report_release_distribution_audit_service.dart';
import '../../services/financial_report_release_distribution_service.dart';
import '../../services/financial_report_release_gate_service.dart';
import 'financial_report_package_integrity_provider.dart';
import 'financial_report_management_measure_reconciliation_provider.dart';
import 'financial_report_pack_provider.dart';
import 'financial_report_release_signoff_provider.dart';

final financialReportReleaseDistributionServiceProvider =
    Provider<FinancialReportReleaseDistributionService>((ref) {
      return const FinancialReportReleaseDistributionService();
    });

final financialReportReleaseDistributionAuditServiceProvider =
    Provider<FinancialReportReleaseDistributionAuditService>((ref) {
      return FinancialReportReleaseDistributionAuditService();
    });

final financialReportReleaseGateServiceProvider =
    Provider<FinancialReportReleaseGateService>((ref) {
      return const FinancialReportReleaseGateService();
    });

final financialReportReleaseControlServiceProvider =
    Provider<FinancialReportReleaseControlService>((ref) {
      return const FinancialReportReleaseControlService();
    });

final financialReportReleaseDistributionProvider = StateNotifierProvider<
  FinancialReportReleaseDistributionNotifier,
  Map<String, List<FinancialReportReleaseDistributionResolution>>
>((ref) {
  return FinancialReportReleaseDistributionNotifier(
    repository: ref.watch(financialReportReleaseDistributionRepositoryProvider),
    auditService: ref.watch(
      financialReportReleaseDistributionAuditServiceProvider,
    ),
  );
});

final currentFinancialReportReleaseDistributionRecipientsProvider =
    Provider<List<FinancialReportReleaseDistributionRecipient>>((ref) {
      return ref
          .watch(financialReportReleaseDistributionServiceProvider)
          .buildRecipients(pack: ref.watch(financialReportPackProvider));
    });

final currentFinancialReportReleaseDistributionResolutionsProvider =
    Provider<List<FinancialReportReleaseDistributionResolution>>((ref) {
      final periodKey = ref.watch(
        currentFinancialReportReleaseSignOffPeriodKeyProvider,
      );
      final resolutions = ref.watch(financialReportReleaseDistributionProvider);
      return List.unmodifiable(resolutions[periodKey] ?? const []);
    });

final currentFinancialReportReleaseDistributionItemsProvider =
    Provider<List<FinancialReportReleaseDistributionItem>>((ref) {
      return ref
          .watch(financialReportReleaseDistributionServiceProvider)
          .buildItems(
            recipients: ref.watch(
              currentFinancialReportReleaseDistributionRecipientsProvider,
            ),
            resolutions: ref.watch(
              currentFinancialReportReleaseDistributionResolutionsProvider,
            ),
          );
    });

final currentFinancialReportReleaseDistributionAuditProvider =
    Provider<List<FinancialReportReleaseDistributionAuditEvent>>((ref) {
      final periodKey = ref.watch(
        currentFinancialReportReleaseSignOffPeriodKeyProvider,
      );
      final repository = ref.watch(
        financialReportReleaseDistributionRepositoryProvider,
      );
      final auditService = ref.watch(
        financialReportReleaseDistributionAuditServiceProvider,
      );
      ref.watch(financialReportReleaseDistributionProvider);
      return auditService.newestFirst(
        repository.loadAuditEvents().where(
          (event) => event.periodKey == periodKey,
        ),
      );
    });

final currentFinancialReportReleaseDistributionLockedReasonProvider =
    Provider<String?>((ref) {
      return ref
          .watch(financialReportReleaseGateServiceProvider)
          .distributionLockedReason(
            signOffItems: ref.watch(
              currentFinancialReportReleaseSignOffItemsProvider,
            ),
            packageIntegrity: ref.watch(
              currentFinancialReportPackageIntegrityProvider,
            ),
            managementMeasureReconciliations: ref.watch(
              currentFinancialReportManagementMeasureReconciliationsProvider,
            ),
          );
    });

final currentFinancialReportReleaseControlSummaryProvider =
    Provider<FinancialReportReleaseControlSummary>((ref) {
      return ref
          .watch(financialReportReleaseControlServiceProvider)
          .summarize(
            signOffItems: ref.watch(
              currentFinancialReportReleaseSignOffItemsProvider,
            ),
            distributionItems: ref.watch(
              currentFinancialReportReleaseDistributionItemsProvider,
            ),
            packageIntegrity: ref.watch(
              currentFinancialReportPackageIntegrityProvider,
            ),
            managementMeasureReconciliations: ref.watch(
              currentFinancialReportManagementMeasureReconciliationsProvider,
            ),
            asOf: DateTime.now(),
          );
    });

class FinancialReportReleaseDistributionNotifier
    extends
        StateNotifier<
          Map<String, List<FinancialReportReleaseDistributionResolution>>
        > {
  final FinancialReportReleaseDistributionRepository repository;
  final FinancialReportReleaseDistributionAuditService auditService;
  var _isDisposed = false;
  Object? _hydrationError;
  Object? _persistenceError;
  late final Future<void> _hydrationFuture;
  Future<void> _mutationTail = Future<void>.value();

  FinancialReportReleaseDistributionNotifier({
    required this.repository,
    required this.auditService,
  }) : super(repository.loadResolutions()) {
    _hydrationFuture = _hydrateFromRepository();
  }

  Future<T> _serializeMutation<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> ensureReady() async {
    await _hydrationFuture;
    final error = _hydrationError;
    if (error != null) {
      throw StateError('Financial report distribution hydration failed: $error');
    }
    final persistenceError = _persistenceError;
    if (persistenceError != null) {
      throw StateError('A previous report distribution save failed; retry pending persistence before another mutation: $persistenceError');
    }
  }

  Future<void> _hydrateFromRepository() async {
    final repository = this.repository;
    if (repository is! HydratableFinancialReportReleaseDistributionRepository) {
      return;
    }

    try {
      await repository.hydrate();
    } catch (error) {
      _hydrationError = error;
      return;
    }
    if (!_isDisposed) {
      state = repository.loadResolutions();
    }
  }

  /// Persists the resolution and its audit evidence before publishing new state.
  /// In-memory repositories provide no durability guarantee.
  Future<FinancialReportReleaseDistributionAuditEvent> recordResolutionAndPersist({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseDistributionItem item,
    required FinancialReportReleaseDistributionResolution resolution,
  }) => _serializeMutation(() async {
    await ensureReady();
    repository.upsertResolution(periodKey: periodKey, resolution: resolution);
    final event = auditService.resolutionSaved(
      periodKey: periodKey,
      periodLabel: periodLabel,
      item: item,
      resolution: resolution,
    );
    repository.appendAuditEvent(event);
    final currentRepository = repository;
    if (currentRepository is HydratableFinancialReportReleaseDistributionRepository) {
      try {
        await currentRepository.persist();
      } catch (error) {
        _persistenceError = error;
        rethrow;
      }
    }
    _persistenceError = null;
    if (!_isDisposed) state = repository.loadResolutions();
    return event;
  });

  /// Retries the latest in-memory snapshot after a failed durable write.
  Future<void> retryPendingPersistence() => _serializeMutation(() async {
    await _hydrationFuture;
    final hydrationError = _hydrationError;
    if (hydrationError != null) {
      throw StateError('Report release hydration failed: $hydrationError');
    }
    final currentRepository = repository;
    if (currentRepository is HydratableFinancialReportReleaseDistributionRepository) {
      try {
        await currentRepository.persist();
      } catch (error) {
        _persistenceError = error;
        rethrow;
      }
    }
    _persistenceError = null;
    if (!_isDisposed) state = repository.loadResolutions();
  });

  /// Clears a resolution and persists its audit evidence before publishing state.
  Future<FinancialReportReleaseDistributionAuditEvent> clearResolutionAndPersist({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseDistributionItem item,
    required String actor,
    DateTime? occurredAt,
  }) => _serializeMutation(() async {
    await ensureReady();
    repository.removeResolution(periodKey: periodKey, recipientId: item.id);
    final event = auditService.cleared(
      periodKey: periodKey,
      periodLabel: periodLabel,
      item: item,
      actor: actor,
      occurredAt: occurredAt,
    );
    repository.appendAuditEvent(event);
    final currentRepository = repository;
    if (currentRepository is HydratableFinancialReportReleaseDistributionRepository) {
      try {
        await currentRepository.persist();
      } catch (error) {
        _persistenceError = error;
        rethrow;
      }
    }
    _persistenceError = null;
    if (!_isDisposed) state = repository.loadResolutions();
    return event;
  });

  void upsertResolution({
    required String periodKey,
    required FinancialReportReleaseDistributionResolution resolution,
  }) {
    repository.upsertResolution(periodKey: periodKey, resolution: resolution);
    state = repository.loadResolutions();
  }

  FinancialReportReleaseDistributionAuditEvent recordResolution({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseDistributionItem item,
    required FinancialReportReleaseDistributionResolution resolution,
  }) {
    repository.upsertResolution(periodKey: periodKey, resolution: resolution);
    final event = auditService.resolutionSaved(
      periodKey: periodKey,
      periodLabel: periodLabel,
      item: item,
      resolution: resolution,
    );
    repository.appendAuditEvent(event);
    state = repository.loadResolutions();
    return event;
  }

  void removeResolution({
    required String periodKey,
    required String recipientId,
  }) {
    repository.removeResolution(periodKey: periodKey, recipientId: recipientId);
    state = repository.loadResolutions();
  }

  FinancialReportReleaseDistributionAuditEvent clearResolution({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseDistributionItem item,
    required String actor,
    DateTime? occurredAt,
  }) {
    repository.removeResolution(periodKey: periodKey, recipientId: item.id);
    final event = auditService.cleared(
      periodKey: periodKey,
      periodLabel: periodLabel,
      item: item,
      actor: actor,
      occurredAt: occurredAt,
    );
    repository.appendAuditEvent(event);
    state = repository.loadResolutions();
    return event;
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

/// Keeps report-release UI unavailable until both independent stores hydrate.
final financialReportReleaseGovernanceReadyProvider = FutureProvider<void>((ref) async {
  await ref.read(financialReportReleaseSignOffProvider.notifier).ensureReady();
  await ref.read(financialReportReleaseDistributionProvider.notifier).ensureReady();
});
