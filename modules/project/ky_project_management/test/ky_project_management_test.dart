import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/ky_project_management.dart';

void main() {
  group('Project snapshot storage ports', () {
    test('requires and normalizes tenant, workspace and principal scope', () {
      final scope = ProjectStorageScope(
        tenantId: ' tenant-a ',
        workspaceId: ' workspace-a ',
        principalId: ' user-a ',
      );
      expect(scope.tenantId, 'tenant-a');
      expect(scope.workspaceId, 'workspace-a');
      expect(scope.principalId, 'user-a');
      expect(
        () => ProjectStorageScope(
          tenantId: '',
          workspaceId: 'workspace-a',
          principalId: 'user-a',
        ),
        throwsArgumentError,
      );
    });

    test('passes explicit storage scope and an immutable snapshot to host', () async {
      ProjectStorageScope? observedScope;
      String? observedKey;
      Map<String, Object?>? persisted;
      final store = CallbackProjectSnapshotStore(
        scope: ProjectStorageScope(
          tenantId: 'tenant-a',
          workspaceId: 'workspace-a',
          principalId: 'user-a',
        ),
        key: ' project.preferences.v1 ',
        readSnapshot: (scope, key) async {
          observedScope = scope;
          observedKey = key;
          return persisted;
        },
        writeSnapshot: (scope, key, snapshot) async {
          observedScope = scope;
          observedKey = key;
          persisted = snapshot;
        },
      );
      await store.write({'density': 'compact'});
      expect(await store.read(), {'density': 'compact'});
      expect(observedScope?.tenantId, 'tenant-a');
      expect(observedScope?.workspaceId, 'workspace-a');
      expect(observedScope?.principalId, 'user-a');
      expect(observedKey, 'project.preferences.v1');
      expect(
        () => persisted!['density'] = 'mutated',
        throwsUnsupportedError,
      );
    });
  });

  group('Project Management public API', () {
    test('exports the canonical project identity type', () {
      expect(ProjectId('portfolio-1').value, 'portfolio-1');
    });

    test('normalizes custom attribute keys and removes duplicate keys', () {
      final attributes = normalizeProjectCustomAttributes([
        const ProjectCustomAttribute(
          key: ' Site Location ',
          label: ' Site Location ',
          type: ProjectCustomAttributeType.text,
          value: ' Bandung ',
        ),
        const ProjectCustomAttribute(
          key: 'site-location',
          label: 'Alternate location',
          type: ProjectCustomAttributeType.text,
          value: ' Jakarta ',
        ),
      ]);

      expect(attributes, hasLength(2));
      expect(attributes[0].key, 'site-location');
      expect(attributes[1].key, 'site-location-2');
      expect(attributes[0].value, 'Bandung');
    });

    test('validates custom attribute values without accepting unsafe URLs', () {
      expect(parseProjectCustomAttributeNumber('1,250.5'), 1250.5);
      expect(parseProjectCustomAttributeWebUrl('javascript:alert(1)'), isNull);
      expect(
        parseProjectCustomAttributeWebUrl('https://example.com')?.host,
        'example.com',
      );
    });

    test('provides reusable project finance ledger records', () {
      const line = ProjectBudgetLine(
        id: 'line-1',
        projectId: 'project-1',
        category: ProjectFinanceCategory.material,
        title: 'Cement',
        owner: 'Procurement',
        plannedAmount: 100,
        committedAmount: 40,
        spentAmount: 25,
      );

      expect(line.remainingAmount, 75);
      expect(line.utilization, 0.25);
    });

    test('normalizes form focus query values', () {
      expect(
        projectFormPanelFocusFromQuery(' attributes '),
        ProjectFormPanelFocus.domainExtensions,
      );
      expect(
        projectFormFocusedAttributeKeyFromQuery(' Site Location '),
        'site-location',
      );
    });
  });
}
