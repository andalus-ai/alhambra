import 'package:flutter/material.dart';

import 'commerce_catalog_product.dart';
import 'commerce_catalog_reader.dart';

/// Presentation-only catalog view. All data access is injected through [reader].
class CommerceCatalogView extends StatelessWidget {
  const CommerceCatalogView({
    required this.reader,
    super.key,
  });

  final CommerceCatalogReader reader;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CommerceCatalogProduct>>(
      future: reader.readProducts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load catalog.'),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => (context as Element).markNeedsBuild(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        final products = snapshot.data ?? const <CommerceCatalogProduct>[];
        if (products.isEmpty) {
          return const Center(child: Text('No catalog products available.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: products.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final product = products[index];
            return ListTile(
              key: ValueKey(product.id),
              title: Text(product.name),
              subtitle: Text([
                if (product.sku case final sku?) 'SKU: $sku',
                if (product.description case final description?)
                  description,
              ].join(' • ')),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (product.priceLabel case final price?)
                    Text(price, style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    product.isAvailable ? 'Available' : 'Unavailable',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
