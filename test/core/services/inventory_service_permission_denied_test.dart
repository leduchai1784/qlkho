import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'package:qlkho/core/services/inventory_service.dart';
import 'package:qlkho/domain/entities/transaction_type.dart';

@GenerateNiceMocks([MockSpec<FirebaseFirestore>()])
import 'inventory_service_permission_denied_test.mocks.dart';

void main() {
  group('InventoryService.permission denied', () {
    test('trả success=false khi Firestore permission denied', () async {
      final fake = FakeFirebaseFirestore();
      final productsCol = fake.collection('products');
      const productId = 'prod-1';
      const userId = 'user-1';

      final mockFirestore = MockFirebaseFirestore();

      when(mockFirestore.collection('products')).thenReturn(productsCol);

      when(
        mockFirestore.runTransaction<(int, String)>(
          any,
          maxAttempts: anyNamed('maxAttempts'),
        ),
      ).thenThrow(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Permission denied',
        ),
      );

      final service = InventoryService(mockFirestore);

      final result = await service.applyInventoryDelta(
        productId: productId,
        type: TransactionType.export,
        quantity: 1,
        createdBy: userId,
      );

      expect(result.success, isFalse);
      expect(result.newStock, isNull);
      expect(
        result.errorMessage,
        'Không thể cập nhật tồn kho. Vui lòng thử lại.',
      );
    });
  });
}

