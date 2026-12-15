import 'package:alhambra_layout_core/layout_core.dart';
import 'package:alhambra_layout_editor/layout_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders generic nodes and reports tap selection', (tester) async {
    final document = LayoutDocument(
      id: 'floor-plan',
      nodes: [
        LayoutNode(
          id: 'table-1',
          kind: 'restaurant.table',
          geometry: const LayoutRect(
            left: 10,
            top: 10,
            width: 100,
            height: 60,
          ),
        ),
      ],
    );
    List<String>? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: LayoutEditorCanvas(
              document: document,
              onDocumentChanged: (_) {},
              onSelectionChanged: (ids) => selected = ids,
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(50, 50));
    await tester.pump();

    expect(selected, ['table-1']);
    expect(find.byType(CustomPaint), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Layout editor canvas')), findsOneWidget);
  });
}
