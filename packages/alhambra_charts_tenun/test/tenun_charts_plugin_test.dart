import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:alhambra_plugin_test/alhambra_plugin_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registers contributions and cleans them up on deactivation', () async {
    final host = AlhambraPluginTestHost();
    final chart = TenunChartDefinition(
      id: 'revenue',
      title: 'Revenue',
      jsonConfig: const {'type': 'bar', 'series': []},
    );
    final plugin = TenunChartsPlugin(
      catalog: TenunChartCatalogAdapter(
        query: ({required limit}) async => [chart],
      ),
    );

    final before = host.snapshot();
    await host.activate(plugin);

    expect(host.isActive(TenunChartsPlugin.pluginId), isTrue);
    expect(
      host.snapshot().differenceFrom(before)['views'],
      1,
    );
    expect(
      host.snapshot().differenceFrom(before)['navigation'],
      1,
    );

    await host.deactivate(TenunChartsPlugin.pluginId);
    expect(host.snapshot().hasSameCountsAs(before), isTrue);
    await host.close();
  });
}
