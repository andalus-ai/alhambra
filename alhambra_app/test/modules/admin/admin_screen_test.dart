import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../modules/admin/screens/admin_layout.dart';
import '../../../../modules/admin/navigation/admin_navigation_composer.dart';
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
  testWidgets('legacy AdminScreen renders host-contributed navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? navigatedId;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AdminScreen(
            body: const Text('Legacy page'),
            legacyNavigationSections: AdminNavigationComposer.compose(
              hostSections: const [
                NavigationSection(
                  id: 'workspace',
                  label: 'Workspace',
                  items: [
                    NavigationItem(
                      id: 'workspace.home',
                      label: 'Home',
                      icon: Icons.home_outlined,
                    ),
                  ],
                ),
              ],
              contributions: const [
                NavigationSection(
                  id: 'commerce',
                  label: 'Commerce',
                  items: [
                    NavigationItem(
                      id: 'commerce.orders',
                      label: 'Orders',
                      icon: Icons.receipt_long_outlined,
                    ),
                  ],
                ),
              ],
            ),
            navigationService: CallbackNavigationService((item) async {
              navigatedId = item.id;
            }),
          ),
        ),
      ),
    );

    expect(find.text('Workspace'), findsOneWidget);
    expect(find.text('Commerce'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    await tester.tap(find.text('Orders'));
    await tester.pump();

    expect(navigatedId, 'commerce.orders');
  });
}


  testWidgets('Admin presentation profiles select their documented layouts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget buildProfile(AdminVisualStyle style) => MaterialApp(
      home: Scaffold(
        body: AdminContentLayout(
          config: AdminShellConfig(
            shell: const ShellConfig(title: 'Administration'),
            style: style,
            overview: const SizedBox(
              key: Key('admin-main-slot'),
              height: 80,
            ),
            identityAccess: const SizedBox(
              key: Key('admin-supporting-slot'),
              height: 80,
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildProfile(AdminVisualStyle.defaultStyle));
    expect(
      tester.getTopLeft(find.byKey(const Key('admin-supporting-slot'))).dx,
      greaterThan(
        tester.getTopLeft(find.byKey(const Key('admin-main-slot'))).dx,
      ),
    );

    await tester.pumpWidget(buildProfile(AdminVisualStyle.standard));
    expect(
      tester.getTopLeft(find.byKey(const Key('admin-supporting-slot'))).dy,
      greaterThan(
        tester.getTopLeft(find.byKey(const Key('admin-main-slot'))).dy,
      ),
    );

    await tester.pumpWidget(buildProfile(AdminVisualStyle.advanced));
    expect(
      tester.getTopLeft(find.byKey(const Key('admin-supporting-slot'))).dx,
      greaterThan(
        tester.getTopLeft(find.byKey(const Key('admin-main-slot'))).dx,
      ),
    );
    expect(tester.takeException(), isNull);
  });

testWidgets('Admin profiles select distinct shared navigation presentations', (
  tester,
) async {
  tester.view.physicalSize = const Size(1440, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  Widget buildProfile(AdminVisualStyle style) => MaterialApp(
    home: AdminShell(
      config: AdminShellConfig(
        shell: ShellConfig(
          title: 'Administration',
          navigationSections: const [
            NavigationSection(
              id: 'workspace',
              label: 'Workspace',
              items: [
                NavigationItem(
                  id: 'workspace.tasks',
                  label: 'Tasks',
                  icon: Icons.task_outlined,
                  badge: '12',
                ),
              ],
            ),
          ],
        ),
        style: style,
        overview: const Text('Overview content'),
      ),
    ),
  );

  await tester.pumpWidget(buildProfile(AdminVisualStyle.defaultStyle));
  final defaultSidebarWidth = tester.getSize(
    find.byKey(const Key('adaptive-navigation-sidebar')),
  ).width;

  await tester.pumpWidget(buildProfile(AdminVisualStyle.standard));
  expect(
    tester.getSize(find.byKey(const Key('adaptive-navigation-sidebar'))).width,
    288,
  );
  expect(find.text('Administration'), findsWidgets);

  await tester.pumpWidget(buildProfile(AdminVisualStyle.advanced));
  expect(
    tester.getSize(find.byKey(const Key('adaptive-navigation-sidebar'))).width,
    248,
  );
  final destination = tester.widget<ListTile>(find.byType(ListTile).first);
  expect(destination.dense, isTrue);
  expect(find.text('12'), findsOneWidget);
  expect(defaultSidebarWidth, isNot(248));
  expect(tester.takeException(), isNull);
});
