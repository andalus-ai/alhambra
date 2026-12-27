import 'package:flutter/widgets.dart';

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
  late Future<CommerceCatalogPage<CommerceCatalogProduct>> _pageFuture;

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
    _pageFuture = widget.reader.readPage(const CommerceCatalogPageRequest());
  }

  void _retry() {
    setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CommerceCatalogPage<CommerceCatalogProduct>>(
      future: _pageFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Text('Loading catalog…'));
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load catalog.'),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _retry,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Retry'),
                  ),
                ),
              ],
            ),
          );
        }
        final products = snapshot.data?.items ??
            const <CommerceCatalogProduct>[];
        if (products.isEmpty) {
          return const Center(child: Text('No catalog products available.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: products.length,
          separatorBuilder: (_, _) => const SizedBox(height: 1),
          itemBuilder: (context, index) {
            final product = products[index];
            final skuLabel =
                product.sku == null ? '' : 'SKU: ${product.sku}';
            final subtitle = [
              skuLabel,
              product.description ?? '',
            ].where((part) => part.isNotEmpty).join(' • ');
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(subtitle),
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
