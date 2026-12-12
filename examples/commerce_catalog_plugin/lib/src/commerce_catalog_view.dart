import 'package:flutter/material.dart';

import 'commerce_catalog_product.dart';
import 'commerce_catalog_reader.dart';

/// Catalog presentation backed by an injected, host-authorized read port.
class CommerceCatalogView extends StatefulWidget {
  const CommerceCatalogView({
    required this.reader,
    super.key,
  });

  final CommerceCatalogReader reader;

  @override
  State<CommerceCatalogView> createState() => _CommerceCatalogViewState();
}

class _CommerceCatalogViewState extends State<CommerceCatalogView> {
  late Future<List<CommerceCatalogProduct>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CommerceCatalogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.reader, widget.reader)) {
      _load();
    }
  }

  void _load() {
    _productsFuture = widget.reader.readProducts();
  }

  void _retry() {
    setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CommerceCatalogProduct>>(
      future: _productsFuture,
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
                TextButton(onPressed: _retry, child: const Text('Retry')),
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
          separatorBuilder: (_, _) => const Divider(height: 1),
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
                  if (product.priceLabel case final price?) Text(price),
                  Text(product.isAvailable ? 'Available' : 'Unavailable'),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
