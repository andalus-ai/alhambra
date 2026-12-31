import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../modules/admin/screens/admin_layout.dart';
import '../../../../modules/admin/widgets/admin_header.dart';

void main() {
  testWidgets('AdminScreen delegates host composition to shared AdminShell', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? navigatedDestination;
    final config = AdminShellConfig(
      shell: ShellConfig(
        title: 'Workspace administration',
        navigationSections: const [
          NavigationSection(
            id: 'administration',
            label: 'ADMINISTRATION',
            items: [
              NavigationItem(
                id: 'admin.users',
                label: 'Users',
                icon: Icons.people_outline,
                route: '/admin/users',
              ),
            ],
          ),
        ],
      ),
      overview: const Semantics(
        label: 'Host-provided admin overview',
        child: Text('Organization overview'),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AdminScreen(
            config: config,
            navigationService: CallbackNavigationService((item) async {
              navigatedDestination = item.id;
            }),
          ),
        ),
      ),
    );

    expect(find.byType(AdminShell), findsOneWidget);
    expect(find.text('Workspace administration'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
    expect(find.bySemanticsLabel('Host-provided admin overview'), findsOneWidget);

    await tester.tap(find.text('Users'));
    await tester.pumpAndSettle();

    expect(navigatedDestination, 'admin.users');
  });

  testWidgets('AdminScreen supports an empty host composition', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: AdminScreen(
            config: AdminShellConfig(
              shell: ShellConfig(title: 'Administration'),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(AdminShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('legacy AdminHeader accepts host-owned account presentation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: AdminHeader(
              title: 'Finance administration',
              accountMenu: const Text('Host account menu'),
              actions: const [Icon(Icons.help_outline)],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Finance administration'), findsOneWidget);
    expect(find.text('Host account menu'), findsOneWidget);
    expect(find.byIcon(Icons.help_outline), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
