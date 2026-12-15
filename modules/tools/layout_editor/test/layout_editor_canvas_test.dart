import 'dart:ui' as ui;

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

  testWidgets('commits a completed node drag as one document update', (tester) async {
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
    LayoutDocument? committed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: LayoutEditorCanvas(
              document: document,
              onDocumentChanged: (next) => committed = next,
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(50, 40));
    await tester.pump();
    await tester.dragFrom(const Offset(50, 40), const Offset(20, 15));
    await tester.pumpAndSettle();

    expect(committed, isNotNull);
    expect(committed!.nodeById('table-1')!.geometry.position,
        const LayoutPoint(30, 25));
    expect(committed!.revision, 1);
  });

  test('renderer registry rejects duplicate component kinds', () {
    void painter(
      ui.Canvas canvas,
      ui.Rect bounds,
      LayoutNode node,
      bool selected,
      double scale,
    ) {}

    expect(
      () => LayoutComponentRegistry([
        LayoutComponentRenderer(kind: 'restaurant.table', paint: painter),
        LayoutComponentRenderer(kind: 'restaurant.table', paint: painter),
      ]),
      throwsArgumentError,
    );
  });

  testWidgets('uses the registered extension renderer for its node kind',
      (tester) async {
    var rendererCalled = false;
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
    final registry = LayoutComponentRegistry([
      LayoutComponentRenderer(
        kind: 'restaurant.table',
        paint: (canvas, bounds, node, selected, scale) {
          rendererCalled = true;
          canvas.drawOval(
            bounds,
            ui.Paint()..color = const ui.Color(0xFF00AA00),
          );
        },
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: LayoutEditorCanvas(
              document: document,
              registry: registry,
              onDocumentChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(rendererCalled, isTrue);
  });


  testWidgets('resizes a selected node from its corner in one commit',
      (tester) async {
    final document = LayoutDocument(
      id: 'floor-plan',
      nodes: [
        LayoutNode(
          id: 'table-1',
          kind: 'restaurant.table',
          geometry: const LayoutRect(
            left: 10, top: 10, width: 100, height: 60,
          ),
        ),
      ],
    );
    LayoutDocument? committed;
  testWidgets('uses host-provided initial viewport for hit testing',
      (tester) async {
    final document = LayoutDocument(
      id: 'viewport-test',
      nodes: [
        LayoutNode(
          id: 'node-1',
          kind: 'generic.box',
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
              onDocumentChanged: (next) => committed = next,
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(50, 40));
    await tester.pump();
    await tester.dragFrom(const Offset(10, 10), const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(committed, isNotNull);
    expect(committed!.revision, 1);
    expect(committed!.nodeById('table-1')!.geometry,
        const LayoutRect(left: 20, top: 20, width: 90, height: 50));
  });

}
