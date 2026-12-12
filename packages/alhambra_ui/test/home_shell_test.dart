import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget slot(String label) => Semantics(
    label: label,
    child: Text(label),
  );

  HomeShellConfig config({
    HomeLayoutMode mode = HomeLayoutMode.adaptive,
  }) => HomeShellConfig(
    shell: const ShellConfig(title: 'My Home'),
    welcome: slot('welcome'),
    quickActions: [slot('create'), slot('search')],
    primaryContent: slot('primary'),
    secondaryContent: slot('secondary'),
    activity: slot('activity'),
    notifications: slot('notifications'),
    layoutMode: mode,
  );

  group('HomeContentLayout', () {
    testWidgets('renders all host-composed slots', (tester) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeContentLayout(config: config()),
          ),
        ),
      );

      for (final label in [
        'welcome',
        'create',
        'search',
        'primary',
        'secondary',
        'activity',
        'notifications',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
    });

    testWidgets('adaptive layout places supporting content in a second column',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeContentLayout(config: config()),
          ),
        ),
      );

      final primary = tester.getRect(find.text('primary'));
      final secondary = tester.getRect(find.text('secondary'));
      expect(secondary.left, greaterThan(primary.left));
    });

    testWidgets('single-column preference stacks all slots', (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeContentLayout(
              config: config(mode: HomeLayoutMode.singleColumn),
            ),
          ),
        ),
      );

      final primary = tester.getRect(find.text('primary'));
      final secondary = tester.getRect(find.text('secondary'));
      expect(secondary.top, greaterThan(primary.top));
    });

    testWidgets('two-column preference safely falls back on narrow screens',
        (tester) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeContentLayout(
              config: config(mode: HomeLayoutMode.twoColumn),
            ),
          ),
        ),
      );

      final primary = tester.getRect(find.text('primary'));
      final secondary = tester.getRect(find.text('secondary'));
      expect(secondary.top, greaterThan(primary.top));
    });

    testWidgets('supports an empty Home composition', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HomeContentLayout(
              config: HomeShellConfig(
                shell: ShellConfig(title: 'Empty Home'),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('HomeShell reuses AppShell navigation and branding',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeShell(
          config: HomeShellConfig(
            shell: ShellConfig(
              title: 'Member Home',
              navigationSections: [
                NavigationSection(
                  id: 'main',
                  label: 'Main',
                  items: [
                    NavigationItem(
                      id: 'home',
                      label: 'Home',
                      icon: Icons.home_outlined,
                    ),
                  ],
                ),
              ],
            ),
            welcome: slot('welcome'),
          ),
        ),
      ),
    );

    expect(find.text('Member Home'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.bySemanticsLabel('welcome'), findsOneWidget);
    expect(find.byType(AppShell), findsOneWidget);
  });
}
