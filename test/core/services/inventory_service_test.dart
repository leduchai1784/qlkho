import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qlkho/core/services/inventory_service.dart';
import 'package:qlkho/domain/entities/transaction_type.dart';

void main() {
  group('InventoryService.applyInventoryDelta', () {
    late FakeFirebaseFirestore fakeFirestore;
    late InventoryService service;
    const productId = 'prod-1';
    const userId = 'user-1';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      service = InventoryService(fakeFirestore);
    });

    Future<void> seedProduct({
      required String id,
      required int stock,
      String name = 'Test Product',
      String qrCode = 'QR001',
    }) async {
      await fakeFirestore.collection('products').doc(id).set({
        'name': name,
        'qrCode': qrCode,
        'stock': stock,
      });
    }

    group('import', () {
      test('tăng stock khi import thành công', () async {
        await seedProduct(id: productId, stock: 10);

        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.import,
          quantity: 5,
          createdBy: userId,
        );

        expect(result.success, isTrue);
        expect(result.newStock, 15);
        expect(result.transactionId, isNotNull);

        final productDoc =
            await fakeFirestore.collection('products').doc(productId).get();
        expect(productDoc.data()!['stock'], 15);

        final txSnap = await fakeFirestore.collection('transactions').get();
        expect(txSnap.docs.length, 1);
        expect(txSnap.docs.first.data()['type'], 'IMPORT');
        expect(txSnap.docs.first.data()['quantity'], 5);
      });

      test('import từ stock 0 lên quantity', () async {
        await seedProduct(id: productId, stock: 0);

        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.import,
          quantity: 100,
          createdBy: userId,
        );

        expect(result.success, isTrue);
        expect(result.newStock, 100);
      });
    });

    group('export', () {
      test('giảm stock khi export thành công', () async {
        await seedProduct(id: productId, stock: 10);

        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.export,
          quantity: 3,
          createdBy: userId,
        );

        expect(result.success, isTrue);
        expect(result.newStock, 7);

        final productDoc =
            await fakeFirestore.collection('products').doc(productId).get();
        expect(productDoc.data()!['stock'], 7);

        final txSnap = await fakeFirestore.collection('transactions').get();
        expect(txSnap.docs.length, 1);
        expect(txSnap.docs.first.data()['type'], 'EXPORT');
        expect(txSnap.docs.first.data()['quantity'], 3);
      });

      test('export toàn bộ stock', () async {
        await seedProduct(id: productId, stock: 5);

        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.export,
          quantity: 5,
          createdBy: userId,
        );

        expect(result.success, isTrue);
        expect(result.newStock, 0);
      });
    });

    group('insufficient stock', () {
      test('fail khi export vượt quá stock', () async {
        await seedProduct(id: productId, stock: 5);

        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.export,
          quantity: 10,
          createdBy: userId,
        );

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('Tồn kho không đủ'));
        expect(result.newStock, isNull);

        final productDoc =
            await fakeFirestore.collection('products').doc(productId).get();
        expect(productDoc.data()!['stock'], 5);

        final txSnap = await fakeFirestore.collection('transactions').get();
        expect(txSnap.docs.length, 0);
      });

      test('export quantity bằng stock+1 thì fail', () async {
        await seedProduct(id: productId, stock: 3);

        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.export,
          quantity: 4,
          createdBy: userId,
        );

        expect(result.success, isFalse);
      });
    });

    group('validation', () {
      setUp(() async {
        await seedProduct(id: productId, stock: 10);
      });

      test('fail khi productId rỗng', () async {
        final result = await service.applyInventoryDelta(
          productId: '  ',
          type: TransactionType.import,
          quantity: 5,
          createdBy: userId,
        );

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('Mã sản phẩm'));
      });

      test('fail khi quantity <= 0', () async {
        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.import,
          quantity: 0,
          createdBy: userId,
        );

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('Số lượng'));
      });

      test('fail khi createdBy rỗng', () async {
        final result = await service.applyInventoryDelta(
          productId: productId,
          type: TransactionType.import,
          quantity: 5,
          createdBy: '  ',
        );

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('Người thực hiện'));
      });

      test('fail khi product không tồn tại', () async {
        final result = await service.applyInventoryDelta(
          productId: 'non-existent-id',
          type: TransactionType.import,
          quantity: 5,
          createdBy: userId,
        );

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('không tồn tại'));
      });
    });
  });
}
