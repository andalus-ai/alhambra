import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the empty state when the host has no dashboard charts',
      (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 900,
          height: 600,
          child: TenunDashboardView(catalog: _FakeCatalog(const [])),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No dashboard charts are available.'), findsOneWidget);
  });

  testWidgets('shows a recoverable error state', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 900,
          height: 600,
          child: TenunDashboardView(catalog: _FailingCatalog()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to load dashboard charts.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}

class _FakeCatalog implements TenunChartCatalog {
  _FakeCatalog(this.charts);

  final List<TenunChartDefinition> charts;

  @override
  Future<List<TenunChartDefinition>> readCharts({int limit = 25}) async =>
      charts;
}

class _FailingCatalog implements TenunChartCatalog {
  @override
  Future<List<TenunChartDefinition>> readCharts({int limit = 25}) async {
    throw StateError('Host analytics unavailable');
  }
}
