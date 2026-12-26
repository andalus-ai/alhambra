import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'commerce_catalog_reader.dart';
import 'commerce_catalog_view.dart';

/// First Alhambra Commerce vertical slice: read-only Product/Catalog browsing.
///
/// The host injects the reader; this plugin does not own Product, pricing,
/// inventory, persistence, customer identity or order workflows.
final class CommerceCatalogPlugin
    implements AlhambraPlugin, DemoDataContributor {
  CommerceCatalogPlugin({required this.reader});

  static const pluginId = 'andalus.commerce.catalog';
  static const viewId = 'andalus.commerce.catalog.view';
  static const capabilityCatalogRead = CapabilityId('commerce.catalog.read');

  final CommerceCatalogReader reader;

  @override
  String get demoDataContributorId => pluginId;

  @override
  int get demoDataSchemaVersion => 1;

  /// Synthetic catalog projections for hosts that explicitly select this
  /// plugin in a demo profile. Production hosts continue to use [reader].
  @override
  List<DemoDataFixture> get demoDataFixtures => [
        DemoDataFixture(
          id: 'product-arabica-001',
          data: {
            'kind': 'catalog-product',
            'id': 'demo-product-arabica-001',
            'name': 'Arabica Coffee',
            'sku': 'DEMO-COF-001',
            'description': 'Single-origin roasted coffee beans, 250 g.',
            'priceLabel': 'Rp 85.000',
            'isAvailable': true,
            'synthetic': true,
          },
        ),
        DemoDataFixture(
          id: 'product-tea-001',
          data: {
            'kind': 'catalog-product',
            'id': 'demo-product-tea-001',
            'name': 'Jasmine Green Tea',
            'sku': 'DEMO-TEA-001',
            'description': 'Fragrant loose-leaf green tea, 100 g.',
            'priceLabel': 'Rp 48.000',
            'isAvailable': true,
            'synthetic': true,
          },
        ),
        DemoDataFixture(
          id: 'product-pastry-001',
          data: {
            'kind': 'catalog-product',
            'id': 'demo-product-pastry-001',
            'name': 'Butter Croissant',
            'sku': 'DEMO-PAS-001',
            'description': 'Freshly baked butter croissant.',
            'priceLabel': 'Rp 22.000',
            'isAvailable': false,
            'synthetic': true,
          },
        ),
      ];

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

  @override
  Future<void> deactivate(PluginContext context) async {}
}
