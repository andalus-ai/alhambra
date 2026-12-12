import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registers the Tenun view and navigation contribution', () async {
    final context = _TestPluginContext();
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

    expect(plugin.metadata.id, TenunChartsPlugin.pluginId);
    await plugin.activate(context);

    expect(context.uiApi.views.contributions, hasLength(1));
    expect(
      context.uiApi.views.contributions.single.id,
      TenunChartsPlugin.viewId,
    );
    expect(context.uiApi.navigation.contributions, hasLength(1));
    expect(
      context.uiApi.navigation.contributions.single.viewId,
      TenunChartsPlugin.viewId,
    );

    await plugin.deactivate(context);
    expect(context.uiApi.views.contributions, hasLength(1));
  });
}

class _TestPluginContext implements PluginContext {
  final _TestPluginUiApi uiApi = _TestPluginUiApi();

  @override
  String get pluginId => TenunChartsPlugin.pluginId;

  @override
  PluginUiApi get ui => uiApi;

  @override
  CommandRegistrar get commands => _UnusedCommandRegistrar();

  @override
  ContextRegistrar get context => _UnusedContextRegistrar();

  @override
  CapabilityService get capabilities => _TestCapabilityService();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestPluginUiApi implements PluginUiApi {
  final _TestViewRegistrar views = _TestViewRegistrar();
  final _TestNavigationRegistrar navigation = _TestNavigationRegistrar();

  @override
  ViewRegistrar get views => this.views;

  @override
  NavigationRegistrar get navigation => this.navigation;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestViewRegistrar implements ViewRegistrar {
  final List<ViewContribution> contributions = [];

  @override
  void register(ViewContribution view) => contributions.add(view);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestNavigationRegistrar implements NavigationRegistrar {
  final List<NavigationContribution> contributions = [];

  @override
  void register(NavigationContribution item) => contributions.add(item);

  @override
  void registerGroup(NavigationGroup group) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedCommandRegistrar implements CommandRegistrar {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedContextRegistrar implements ContextRegistrar {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestCapabilityService implements CapabilityService {
  @override
  bool supports(String capabilityId) => capabilityId.isNotEmpty;
}
