import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'commerce_catalog_reader.dart';
import 'commerce_catalog_view.dart';

/// First Alhambra Commerce vertical slice: read-only Product/Catalog browsing.
///
/// The host injects the reader; this plugin does not own Product, pricing,
/// inventory, persistence, customer identity or order workflows.
final class CommerceCatalogPlugin implements AlhambraPlugin {
  CommerceCatalogPlugin({required this.reader});

  static const pluginId = 'andalus.commerce.catalog';
  static const viewId = 'andalus.commerce.catalog.view';
  static const capabilityCatalogRead = CapabilityId('commerce.catalog.read');

  final CommerceCatalogReader reader;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Commerce Catalog',
        version: '0.1.0',
        description: 'Read-only product catalog presentation.',
        capabilities: [capabilityCatalogRead],
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: viewId,
        ownerId: context.pluginId,
        title: 'Catalog',
        icon: null,
        preferredPlacement: ViewPlacement.sidebar,
        builder: (_) => CommerceCatalogView(reader: reader),
      ),
    );
    context.ui.navigation.register(
      NavigationContribution(
        id: 'andalus.commerce.catalog.navigation',
        ownerId: context.pluginId,
        groupId: BuiltInNavigationGroups.management.id,
        label: 'Catalog',
        viewId: viewId,
        order: 50,
      ),
    );
  }
}

  @override
  Future<void> deactivate(PluginContext context) async {}
