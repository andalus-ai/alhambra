import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_dashboard_project/dashboard/analytic_screen.dart';

void main() {
  testWidgets(
    'prompts the host to connect visitor analytics',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: AnalyticScreen()),
          ),
        ),
      );

      expect(
        find.text(
          'Connect the host analytics capability to display visitor analytics.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders the empty Tenun catalog state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AnalyticScreen(catalog: _EmptyChartCatalog()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No dashboard charts are available.'), findsOneWidget);
    expect(find.text('43,210'), findsNothing);
    expect(find.text('/home'), findsNothing);
    expect(find.text('Mobile'), findsNothing);
  });
}

class _EmptyChartCatalog implements TenunChartCatalog {
  @override
  Future<List<TenunChartDefinition>> readCharts({int limit = 25}) async => [];
}
