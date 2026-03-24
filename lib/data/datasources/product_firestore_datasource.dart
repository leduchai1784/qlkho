import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/services/firebase_service.dart';
import '../../core/services/firestore_service.dart';
import '../models/product_model.dart';

class ProductFirestoreDataSource {
  ProductFirestoreDataSource(this._firestore);

  final FirestoreService _firestore;

  Future<ProductModel?> getByQrCode(String qrCode) async {
    final raw = qrCode.trim();
    if (raw.isEmpty) return null;

    // 1) Ưu tiên tìm theo doc id (product_id) vì QR mới encode product_id.
    final byId = await _firestore.products().doc(raw).get();
    if (byId.exists) return ProductModel.fromDoc(byId);

    // 2) Fallback theo field qrCode.
    final q = await _firestore
        .products()
        .where('qrCode', isEqualTo: raw)
        .limit(1)
        .get();
    if (q.docs.isNotEmpty) return ProductModel.fromDoc(q.docs.first);

    // 3) Fallback theo field qr_code (legacy/spec).
    final qLegacy = await _firestore
        .products()
        .where('qr_code', isEqualTo: raw)
        .limit(1)
        .get();
    if (qLegacy.docs.isEmpty) return null;
    return ProductModel.fromDoc(qLegacy.docs.first);
  }

  Stream<List<ProductModel>> watchAll() {
    return _firestore
        .products()
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(ProductModel.fromDoc).toList(growable: false),
        );
  }

  Future<ProductModel?> getById(String id) async {
    final doc = await _firestore.products().doc(id).get();
    if (!doc.exists) return null;
    return ProductModel.fromDoc(doc);
  }

  Future<void> create(ProductModel model) async {
    final ref = _firestore.products().doc();
    final payload = model.toFirestore();
    payload['product_id'] = ref.id;
    payload['qrCode'] = ref.id;
    payload['qr_code'] = ref.id;
    await ref.set(payload);
  }

  Future<void> update(ProductModel model) async {
    await _firestore
        .products()
        .doc(model.id)
        .set(model.toFirestore(), SetOptions(merge: true));
  }

  Future<void> delete(String productId) async {
    await _firestore.products().doc(productId).delete();
  }

  Future<void> updateStock({
    required String productId,
    required int newStock,
  }) async {
    await _firestore.products().doc(productId).update({'stock': newStock});
  }

  /// Cập nhật tồn kho kiểu transaction để tránh race-condition.
  Future<int> incrementStockTransaction({
    required String productId,
    required int delta,
  }) async {
    final docRef = _firestore.products().doc(productId);
    return FirebaseService.firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final current = (snap.data()?['stock'] as num?)?.toInt() ?? 0;
      final next = current + delta;
      if (next < 0) {
        throw StateError('Stock không đủ để trừ.');
      }
      tx.update(docRef, {'stock': next});
      return next;
    });
  }
}
