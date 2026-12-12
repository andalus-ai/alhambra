import 'package:flutter/widgets.dart';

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
          return const Center(child: Text('Loading catalog…'));
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load catalog.'));
        }
        final products = snapshot.data ?? const <CommerceCatalogProduct>[];
        if (products.isEmpty) {
          return const Center(child: Text('No catalog products available.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: products.length,
          separatorBuilder: (_, _) => const SizedBox(height: 1),
          itemBuilder: (context, index) {
            final product = products[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.name),
                        if (product.sku case final sku?) Text('SKU: $sku'),
                        if (product.description case final description?)
                          Text(description),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(product.priceLabel ?? ''),
                      Text(product.isAvailable ? 'Available' : 'Unavailable'),
                    ],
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
