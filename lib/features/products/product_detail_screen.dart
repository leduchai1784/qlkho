import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firebase_service.dart';
import '../../core/constants/app_routes.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết sản phẩm'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(AppRoutes.productEditById(productId)),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code),
            onPressed: () => context.push(AppRoutes.productQrById(productId)),
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseService.firestore
            .collection('products')
            .doc(productId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Không tìm thấy sản phẩm'));
          }
          final data = snapshot.data!.data()!;
          final name = (data['name'] ?? '').toString();
          final sku = (data['sku'] ?? '').toString();
          final category = (data['category'] ?? '').toString();
          final stock =
              ((data['quantity'] ?? data['stock']) as num?)?.toInt() ?? 0;
          final minStock = (data['minimumStock'] as num?)?.toInt() ?? 0;
          final desc = (data['description'] ?? '').toString();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text('SKU: $sku'),
                      const SizedBox(height: 8),
                      Text('Category: $category'),
                      const SizedBox(height: 8),
                      Text(
                        'Tồn kho: $stock',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('Tối thiểu: $minStock'),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(desc),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.productQrById(productId)),
                icon: const Icon(Icons.qr_code),
                label: const Text('Xem QR code'),
              ),
            ],
          );
        },
      ),
    );
  }
}
