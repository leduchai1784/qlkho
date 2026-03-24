import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qlkho/core/services/inventory_service.dart';
import 'package:qlkho/domain/entities/transaction_type.dart';

void main() {
  group('InventoryService.export > stock', () {
    test('trả success=false khi xuất vượt tồn', () async {
      final fake = FakeFirebaseFirestore();
      final service = InventoryService(fake);

      const productId = 'prod-1';
      const userId = 'user-1';

      await fake.collection('products').doc(productId).set({
        'name': 'Test',
        'qrCode': 'QR001',
        'stock': 5,
        'minimumStock': 0,
        'sku': 'SKU-1',
      });

      final result = await service.applyInventoryDelta(
        productId: productId,
        type: TransactionType.export,
        quantity: 10,
        createdBy: userId,
      );

      expect(result.success, isFalse);
      expect(result.errorMessage, isNotNull);
      expect(result.errorMessage, contains('Tồn kho không đủ'));
      expect(result.newStock, isNull);

      final productDoc = await fake.collection('products').doc(productId).get();
      expect((productDoc.data()!['stock'] as num).toInt(), 5);

      final txSnap = await fake.collection('transactions').get();
      expect(txSnap.docs.length, 0);
    });
  });
}

