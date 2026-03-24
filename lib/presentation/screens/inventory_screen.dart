import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/product.dart';
import '../providers/core_providers.dart';
import '../widgets/inventory_table.dart';

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(productRepositoryProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tồn kho',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          StreamBuilder<List<Product>>(
            stream: repo.watchAll(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Không tải được dữ liệu tồn kho: ${snapshot.error}'),
                  ),
                );
              }

              final products = snapshot.data ?? const <Product>[];
              if (products.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Chưa có dữ liệu sản phẩm trong kho.'),
                  ),
                );
              }

              final rows = products
                  .map(
                    (p) => InventoryRow(
                      productName: p.name,
                      sku: p.sku,
                      stock: p.quantity,
                      minStock: p.minimumStock,
                    ),
                  )
                  .toList(growable: false);
              return InventoryTable(rows: rows);
            },
          ),
        ],
      ),
    );
  }
}
