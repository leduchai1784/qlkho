import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/product.dart';

class ProductModel extends Product {
  const ProductModel({
    required super.id,
    required super.name,
    super.category,
    required super.sku,
    required super.qrCode,
    required super.price,
    required super.stock,
    required super.minimumStock,
    required super.description,
    required super.createdAt,
  });

  factory ProductModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final createdAt = data['createdAt'];
    return ProductModel(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      category: (data['category'] ?? '').toString(),
      sku: (data['sku'] ?? '').toString(),
      qrCode: ((data['qr_code'] ?? data['qrCode']) ?? '').toString(),
      price: (data['price'] as num?)?.toDouble() ?? 0,
      stock: ((data['quantity'] ?? data['stock']) as num?)?.toInt() ?? 0,
      minimumStock: (data['minimumStock'] as num?)?.toInt() ?? 0,
      description: (data['description'] ?? '').toString(),
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'product_id': id,
    'name': name,
    'product_name': name,
    'category': category,
    'sku': sku,
    'qrCode': qrCode,
    'qr_code': qrCode,
    'price': price,
    'stock': stock,
    'quantity': stock,
    'minimumStock': minimumStock,
    'description': description,
    'createdAt': Timestamp.fromDate(createdAt),
    'created_at': Timestamp.fromDate(createdAt),
  };
}
