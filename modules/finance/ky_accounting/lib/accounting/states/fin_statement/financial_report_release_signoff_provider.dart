import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../models/financial_report_release_signoff.dart';
import '../../repositories/financial_report_release_signoff_repository_provider.dart';
import '../../services/financial_report_release_signoff_audit_service.dart';
import '../../services/financial_report_release_signoff_service.dart';
import '../accounting_policy_provider.dart';
import 'financial_period_close_provider.dart';
import 'financial_provider.dart';
import 'financial_report_pack_provider.dart';

final financialReportReleaseSignOffServiceProvider =
    Provider<FinancialReportReleaseSignOffService>((ref) {
      return const FinancialReportReleaseSignOffService();
    });

final financialReportReleaseSignOffAuditServiceProvider =
    Provider<FinancialReportReleaseSignOffAuditService>((ref) {
      return FinancialReportReleaseSignOffAuditService();
    });

final financialReportReleaseSignOffProvider = StateNotifierProvider<
  FinancialReportReleaseSignOffNotifier,
  Map<String, List<FinancialReportReleaseSignOffResolution>>
>((ref) {
  return FinancialReportReleaseSignOffNotifier(
    repository: ref.watch(financialReportReleaseSignOffRepositoryProvider),
    auditService: ref.watch(financialReportReleaseSignOffAuditServiceProvider),
  );
});

final currentFinancialReportReleaseSignOffPeriodKeyProvider = Provider<String>((
  ref,
) {
  final period = ref.watch(selectedFinancialPeriodProvider);
  return ref
      .watch(financialPeriodCloseServiceProvider)
      .periodKey(
        periodLabel: period.label,
        periodStart: period.startDate,
        periodEnd: period.endDate,
      );
});

final currentFinancialReportReleaseSignOffRequirementsProvider =
    Provider<List<FinancialReportReleaseSignOffRequirement>>((ref) {
      return ref
          .watch(financialReportReleaseSignOffServiceProvider)
          .buildRequirements(
            pack: ref.watch(financialReportPackProvider),
            policy: ref.watch(accountingPolicyProvider),
          );
    });

final currentFinancialReportReleaseSignOffResolutionsProvider =
    Provider<List<FinancialReportReleaseSignOffResolution>>((ref) {
      final periodKey = ref.watch(
        currentFinancialReportReleaseSignOffPeriodKeyProvider,
      );
      final resolutions = ref.watch(financialReportReleaseSignOffProvider);
      return List.unmodifiable(resolutions[periodKey] ?? const []);
    });

final currentFinancialReportReleaseSignOffItemsProvider =
    Provider<List<FinancialReportReleaseSignOffItem>>((ref) {
      return ref
          .watch(financialReportReleaseSignOffServiceProvider)
          .buildReviewItems(
            requirements: ref.watch(
              currentFinancialReportReleaseSignOffRequirementsProvider,
            ),
            resolutions: ref.watch(
              currentFinancialReportReleaseSignOffResolutionsProvider,
            ),
          );
    });

final currentFinancialReportReleaseSignOffAuditProvider = Provider<
  List<FinancialReportReleaseSignOffAuditEvent>
>((ref) {
  final periodKey = ref.watch(
    currentFinancialReportReleaseSignOffPeriodKeyProvider,
  );
  final repository = ref.watch(financialReportReleaseSignOffRepositoryProvider);
  final auditService = ref.watch(
    financialReportReleaseSignOffAuditServiceProvider,
  );
  ref.watch(financialReportReleaseSignOffProvider);
  return auditService.newestFirst(
    repository.loadAuditEvents().where((event) => event.periodKey == periodKey),
  );
});

class FinancialReportReleaseSignOffNotifier
    extends
        StateNotifier<
          Map<String, List<FinancialReportReleaseSignOffResolution>>
        > {
  final FinancialReportReleaseSignOffRepository repository;
  final FinancialReportReleaseSignOffAuditService auditService;
  var _isDisposed = false;
  Object? _hydrationError;
  Object? _persistenceError;
  late final Future<void> _hydrationFuture;
  Future<void> _mutationTail = Future<void>.value();

  FinancialReportReleaseSignOffNotifier({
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
      throw StateError('Financial report sign-off hydration failed: $error');
    }
    final persistenceError = _persistenceError;
    if (persistenceError != null) {
      throw StateError('A previous report sign-off save failed; retry pending persistence before another mutation: $persistenceError');
    }
  }

  Future<void> _hydrateFromRepository() async {
    final repository = this.repository;
    if (repository is! HydratableFinancialReportReleaseSignOffRepository) {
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
  Future<FinancialReportReleaseSignOffAuditEvent> recordResolutionAndPersist({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseSignOffItem item,
    required FinancialReportReleaseSignOffResolution resolution,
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
    if (currentRepository is HydratableFinancialReportReleaseSignOffRepository) {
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
    if (currentRepository is HydratableFinancialReportReleaseSignOffRepository) {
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
  Future<FinancialReportReleaseSignOffAuditEvent> clearResolutionAndPersist({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseSignOffItem item,
    required String actor,
    DateTime? occurredAt,
  }) => _serializeMutation(() async {
    await ensureReady();
    repository.removeResolution(periodKey: periodKey, requirementId: item.id);
    final event = auditService.cleared(
      periodKey: periodKey,
      periodLabel: periodLabel,
      item: item,
      actor: actor,
      occurredAt: occurredAt,
    );
    repository.appendAuditEvent(event);
    final currentRepository = repository;
    if (currentRepository is HydratableFinancialReportReleaseSignOffRepository) {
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
    required FinancialReportReleaseSignOffResolution resolution,
  }) {
    repository.upsertResolution(periodKey: periodKey, resolution: resolution);
    state = repository.loadResolutions();
  }

  FinancialReportReleaseSignOffAuditEvent recordResolution({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseSignOffItem item,
    required FinancialReportReleaseSignOffResolution resolution,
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
    required String requirementId,
  }) {
    repository.removeResolution(
      periodKey: periodKey,
      requirementId: requirementId,
    );
    state = repository.loadResolutions();
  }

  FinancialReportReleaseSignOffAuditEvent clearResolution({
    required String periodKey,
    required String periodLabel,
    required FinancialReportReleaseSignOffItem item,
    required String actor,
    DateTime? occurredAt,
  }) {
    repository.removeResolution(periodKey: periodKey, requirementId: item.id);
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
