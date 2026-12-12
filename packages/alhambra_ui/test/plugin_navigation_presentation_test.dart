import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Plugin navigation presentation', () {
    testWidgets('renders grouped destinations and preserves selection by ID',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = ShellController();
      await tester.pumpWidget(
        MaterialApp(
          home: _MutableNavigationHost(controller: controller),
        ),
      );

      expect(find.text('CORE'), findsOneWidget);
      expect(find.text('EXTENSIONS'), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Projects'), findsOneWidget);

      await tester.tap(find.text('Projects'));
      await tester.pumpAndSettle();
      expect(controller.state.selectedNavigationId, 'plugin.projects');

      await tester.tap(find.text('Remove plugin'));
      await tester.pumpAndSettle();

      expect(controller.state.selectedNavigationId, 'core.dashboard');
      expect(find.text('Projects'), findsNothing);
      expect(find.text('Dashboard'), findsOneWidget);
    });

    testWidgets('renders safely with no navigation destinations', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: AppShell(
            config: ShellConfig(title: 'Empty host'),
            child: Text('Host content'),
          ),
        ),
      );

      expect(find.text('Host content'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });
}

class _MutableNavigationHost extends StatefulWidget {
  final ShellController controller;

  const _MutableNavigationHost({required this.controller});

  @override
  State<_MutableNavigationHost> createState() => _MutableNavigationHostState();
}

class _MutableNavigationHostState extends State<_MutableNavigationHost> {
  bool _includePlugin = true;

  List<NavigationSection> get _sections => [
        const NavigationSection(
          id: 'core',
          label: 'CORE',
          items: [
            NavigationItem(
              id: 'core.dashboard',
              label: 'Dashboard',
              icon: Icons.dashboard_outlined,
            ),
          ],
        ),
        if (_includePlugin)
          const NavigationSection(
            id: 'plugin.projects',
            label: 'EXTENSIONS',
            items: [
              NavigationItem(
                id: 'plugin.projects',
                label: 'Projects',
                icon: Icons.work_outline,
              ),
            ],
          ),
      ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextButton(
          onPressed: () => setState(() => _includePlugin = false),
          child: const Text('Remove plugin'),
        ),
        Expanded(
          child: AppShell(
            controller: widget.controller,
            config: ShellConfig(
              title: 'Navigation host',
              navigationSections: _sections,
            ),
            child: const Text('Selected content'),
          ),
        ),
      ],
    );
  }
}
