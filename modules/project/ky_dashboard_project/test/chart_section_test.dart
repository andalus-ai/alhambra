import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_dashboard_project/dashboard/chart_section.dart';

void main() {
  testWidgets(
    'prompts the host to connect authorized analytics',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: ChartSection()),
          ),
        ),
      );

      expect(
        find.text(
          'Connect the host analytics capability to display project '
          'performance charts.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'shows the empty catalog state without local demo charts',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChartSection(catalog: _EmptyChartCatalog()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No dashboard charts are available.'), findsOneWidget);
    },
  );
}

class _EmptyChartCatalog implements TenunChartCatalog {
  @override
  Future<List<TenunChartDefinition>> readCharts({int limit = 25}) async => [];
}
