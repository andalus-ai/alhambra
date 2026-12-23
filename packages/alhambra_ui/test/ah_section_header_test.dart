import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AHSectionHeader renders leading, title, subtitle and trailing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AHSectionHeader(
            leading: const Icon(Icons.restaurant),
            title: 'Dining room',
            subtitle: 'Current service',
            trailing: const Text('12 active'),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.restaurant), findsOneWidget);
    expect(find.text('Dining room'), findsOneWidget);
    expect(find.text('Current service'), findsOneWidget);
    expect(find.text('12 active'), findsOneWidget);
  });

  testWidgets('AHSectionHeader supports consumer typography and truncation', (
    tester,
  ) async {
    const style = TextStyle(fontSize: 13, fontWeight: FontWeight.w700);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 120,
            child: AHSectionHeader(
              title: 'A very long section title that must truncate',
              titleStyle: style,
              trailing: const Text('Count'),
            ),
          ),
        ),
      ),
    );

    final title = tester.widget<Text>(find.textContaining('A very long'));
    expect(title.style, style);
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
  });

  testWidgets('AHSectionHeader allows title-only compact heading', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AHSectionHeader(title: 'Products')),
      ),
    );

    expect(find.text('Products'), findsOneWidget);
    expect(find.byType(Column), findsOneWidget);
  });
}
