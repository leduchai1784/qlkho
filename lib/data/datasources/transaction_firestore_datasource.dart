import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/services/firestore_service.dart';
import '../../domain/entities/transaction_type.dart';

class TransactionFirestoreDataSource {
  TransactionFirestoreDataSource(this._firestore);

  final FirestoreService _firestore;

  Future<void> createTransaction({
    required String productId,
    required String productName,
    required String productQr,
    required TransactionType type,
    required int quantity,
    required String createdBy,
    required DateTime createdAt,
  }) async {
    final docRef = _firestore.transactions().doc();
    await docRef.set({
      'id': docRef.id,
      'productId': productId,
      'productName': productName,
      'productQr': productQr,
      'type': type.toFirestore(),
      'quantity': quantity,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      // Legacy fields (nếu còn transaction cũ hoặc code cũ).
      'userId': createdBy,
      'timestamp': Timestamp.fromDate(createdAt),
    });
  }
}

