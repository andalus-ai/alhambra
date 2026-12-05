import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter_test/flutter_test.dart';

class _Verifier implements PluginInstallBackupArtifactVerifier {
  final Map<String, PluginInstallBackupComponentCheck> checks;

  _Verifier(this.checks);

  @override
  Future<PluginInstallBackupComponentCheck> verifyComponent(
    PluginInstallBackupComponent component,
  ) async =>
      checks[component.componentId] ??
      PluginInstallBackupComponentCheck(
        componentId: component.componentId,
        status: PluginInstallBackupCheckStatus.unavailable,
        checkedAt: DateTime.utc(2026, 12, 5),
        detail: 'No test result configured.',
      );
}

PluginInstallBackupComponent _component(
  String id,
  PluginInstallBackupComponentKind kind, {
  bool required = true,
  String group = 'snapshot-1',
}) =>
    PluginInstallBackupComponent(
      componentId: id,
      kind: kind,
      objectReference: 'object://backup/$id',
      consistencyGroupId: group,
      capturedAt: DateTime.utc(2026, 12, 4, 10),
      byteLength: 128,
      digestAlgorithm: 'sha256',
      digest: List.filled(64, 'a').join(),
      required: required,
    );

PluginInstallBackupManifest _manifest({
  String group = 'snapshot-1',
  bool includeFilesystem = true,
}) =>
    PluginInstallBackupManifest(
      backupId: 'backup-1',
      createdAt: DateTime.utc(2026, 12, 4, 11),
      formatVersion: 1,
      components: [
        _component('journal', PluginInstallBackupComponentKind.journalDatabase, group: group),
        _component('installed', PluginInstallBackupComponentKind.installedPluginRecords, group: group),
        if (includeFilesystem)
          _component('filesystem', PluginInstallBackupComponentKind.pluginFilesystem, group: group),
      ],
    );

PluginInstallBackupComponentCheck _passed(String id) =>
    PluginInstallBackupComponentCheck(
      componentId: id,
      status: PluginInstallBackupCheckStatus.passed,
      digestMatches: true,
      readable: true,
      checkedAt: DateTime.utc(2026, 12, 5),
    );

void main() {
  group('Plugin installation backup contracts', () {
    test('requires unique component IDs and non-empty inventory', () {
      expect(
        () => PluginInstallBackupManifest(
          backupId: 'empty',
          createdAt: DateTime.utc(2026, 12, 4),
          formatVersion: 1,
          components: const [],
        ),
        throwsArgumentError,
      );
      expect(
        () => PluginInstallBackupManifest(
          backupId: 'duplicate',
          createdAt: DateTime.utc(2026, 12, 4, 11),
          formatVersion: 1,
          components: [
            _component('same', PluginInstallBackupComponentKind.journalDatabase),
            _component('same', PluginInstallBackupComponentKind.installedPluginRecords),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('detects missing coordinated component and mismatched snapshot groups', () {
      expect(_manifest(includeFilesystem: false).consistencyFindings(), isNotEmpty);
      expect(_manifest(group: 'different-snapshot').consistencyFindings(), isEmpty);
      final mismatched = PluginInstallBackupManifest(
        backupId: 'mixed',
        createdAt: DateTime.utc(2026, 12, 4, 11),
        formatVersion: 1,
        components: [
          _component('journal', PluginInstallBackupComponentKind.journalDatabase),
          _component('installed', PluginInstallBackupComponentKind.installedPluginRecords, group: 'snapshot-2'),
          _component('filesystem', PluginInstallBackupComponentKind.pluginFilesystem),
        ],
      );
      expect(mismatched.consistencyFindings(), isNotEmpty);
    });

    test('verifies a complete manifest when every required artifact passes', () async {
      final manifest = _manifest();
      final report = await PluginInstallBackupVerificationService(_Verifier({
        'journal': _passed('journal'),
        'installed': _passed('installed'),
        'filesystem': _passed('filesystem'),
      })).verify(manifest);

      expect(report.status, PluginInstallBackupVerificationStatus.verified);
      expect(report.checks, hasLength(3));
      expect(report.findings, isEmpty);
    });

    test('fails when a required artifact has a digest mismatch', () async {
      final manifest = _manifest();
      final report = await PluginInstallBackupVerificationService(_Verifier({
        'journal': PluginInstallBackupComponentCheck(
          componentId: 'journal',
          status: PluginInstallBackupCheckStatus.passed,
          digestMatches: false,
          readable: true,
          checkedAt: DateTime.utc(2026, 12, 5),
        ),
        'installed': _passed('installed'),
        'filesystem': _passed('filesystem'),
      })).verify(manifest);

      expect(report.status, PluginInstallBackupVerificationStatus.failed);
    });

    test('returns incomplete when a required artifact cannot be checked', () async {
      final manifest = _manifest();
      final report = await PluginInstallBackupVerificationService(_Verifier({
        'journal': _passed('journal'),
        'installed': _passed('installed'),
      })).verify(manifest);

      expect(report.status, PluginInstallBackupVerificationStatus.incomplete);
    });

    test('returns incomplete for a component group mismatch', () async {
      final manifest = PluginInstallBackupManifest(
        backupId: 'mixed',
        createdAt: DateTime.utc(2026, 12, 4, 11),
        formatVersion: 1,
        components: [
          _component('journal', PluginInstallBackupComponentKind.journalDatabase),
          _component('installed', PluginInstallBackupComponentKind.installedPluginRecords, group: 'snapshot-2'),
          _component('filesystem', PluginInstallBackupComponentKind.pluginFilesystem),
        ],
      );
      final report = await PluginInstallBackupVerificationService(_Verifier({
        'journal': _passed('journal'),
        'installed': _passed('installed'),
        'filesystem': _passed('filesystem'),
      })).verify(manifest);

      expect(report.status, PluginInstallBackupVerificationStatus.incomplete);
      expect(report.findings, isNotEmpty);
    });

    test('measures restore duration and validates non-negative objectives', () {
      final report = PluginInstallBackupRestoreReport(
        backupId: 'backup-1',
        status: PluginInstallBackupRestoreStatus.restoredAndVerified,
        startedAt: DateTime.utc(2026, 12, 5, 10),
        completedAt: DateTime.utc(2026, 12, 5, 10, 2),
        targetId: 'isolated-dr-1',
        productionStateModified: false,
      );
      expect(report.duration, const Duration(minutes: 2));
      expect(
        () => PluginInstallRecoveryObjectives(
          recoveryTimeObjective: const Duration(seconds: -1),
        ),
        throwsArgumentError,
      );
    });
  });
}
