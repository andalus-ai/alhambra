import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget slot(String label) => Semantics(label: label, child: Text(label));

  AdminShellConfig config({AdminLayoutMode mode = AdminLayoutMode.adaptive}) =>
      AdminShellConfig(
        shell: const ShellConfig(title: 'Administration'),
        overview: slot('overview'),
        organizationOverview: slot('organization'),
        identityAccess: slot('identity-access'),
        moduleAdministration: slot('modules'),
        audit: slot('audit'),
        operations: slot('operations'),
        layoutMode: mode,
      );

  group('AdminContentLayout', () {
    testWidgets('renders all host-composed administration sections', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(700, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AdminContentLayout(config: config())),
        ),
      );

      for (final label in [
        'overview',
        'organization',
        'identity-access',
        'modules',
        'audit',
        'operations',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
    });

    testWidgets('adaptive wide layout separates primary and support areas', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AdminContentLayout(config: config())),
        ),
      );

      expect(
        tester.getRect(find.text('organization')).left,
        greaterThan(tester.getRect(find.text('modules')).left),
      );
    });

    testWidgets('single-column preference stacks all sections', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminContentLayout(
              config: config(mode: AdminLayoutMode.singleColumn),
            ),
          ),
        ),
      );

      expect(
        tester.getRect(find.text('organization')).top,
        greaterThan(tester.getRect(find.text('modules')).top),
      );
    });

    testWidgets('two-column preference falls back on narrow screens', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminContentLayout(
              config: config(mode: AdminLayoutMode.twoColumn),
            ),
          ),
        ),
      );

      expect(
        tester.getRect(find.text('organization')).top,
        greaterThan(tester.getRect(find.text('modules')).top),
      );
    });

    testWidgets('supports an empty administration composition', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdminContentLayout(
              config: AdminShellConfig(
                shell: ShellConfig(title: 'Empty Admin'),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('AdminShell reuses AppShell branding and navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminShell(
          config: AdminShellConfig(
            shell: ShellConfig(
              title: 'Admin Console',
              navigationSections: [
                NavigationSection(
                  id: 'admin',
                  label: 'Admin',
                  items: [
                    NavigationItem(
                      id: 'settings',
                      label: 'Settings',
                      icon: Icons.settings_outlined,
                    ),
                  ],
                ),
              ],
            ),
            overview: slot('overview'),
          ),
        ),
      ),
    );

    expect(find.text('Admin Console'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.bySemanticsLabel('overview'), findsOneWidget);
  });
}
