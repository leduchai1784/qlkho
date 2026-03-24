import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'package:qlkho/core/services/firestore_service.dart';
import 'package:qlkho/data/datasources/product_firestore_datasource.dart';

@GenerateNiceMocks([MockSpec<FirestoreService>()])
import 'product_firestore_datasource_test.mocks.dart';

void main() {
  group('ProductFirestoreDataSource.getByQrCode', () {
    test('invalid QR code -> trả null', () async {
      final fake = FakeFirebaseFirestore();

      await fake.collection('products').doc('prod-1').set({
        'name': 'Test',
        'sku': 'SKU-1',
        'qrCode': 'QR_VALID',
        'price': 0,
        'stock': 0,
        'minimumStock': 0,
        'description': '',
        'createdAt': Timestamp.now(),
      });

      final mockFirestoreService = MockFirestoreService();
      when(mockFirestoreService.products()).thenReturn(fake.collection('products'));

      final ds = ProductFirestoreDataSource(mockFirestoreService);

      final product = await ds.getByQrCode('QR_INVALID');
      expect(product, isNull);
    });
  });
}

