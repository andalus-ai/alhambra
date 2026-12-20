import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('inline notice renders icon, title, message and trailing action', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AHInlineNotice(
            icon: Icons.warning_amber_rounded,
            title: 'Stale snapshot',
            message: 'Updated 22m ago',
            backgroundColor: Colors.white,
            borderColor: Colors.blue,
            trailing: TextButton(
              onPressed: () => tapped = true,
              child: const Text('Refresh'),
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.text('Stale snapshot'), findsOneWidget);
    expect(find.text('Updated 22m ago'), findsOneWidget);
    await tester.tap(find.text('Refresh'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('inline notice exposes live-region semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AHInlineNotice(
              icon: Icons.check_circle_outline,
              message: 'Action completed',
              semanticsLabel: 'Action completed',
              liveRegion: true,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Action completed'), findsOneWidget);
      final node = tester.getSemantics(find.bySemanticsLabel('Action completed'));
      expect(node.hasFlag(SemanticsFlag.isLiveRegion), isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('inline notice constrains message lines', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AHInlineNotice(
            message: 'A long status message that should be limited',
            messageMaxLines: 1,
          ),
        ),
      ),
    );

    final text = tester.widget<Text>(
      find.text('A long status message that should be limited'),
    );
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });
}
