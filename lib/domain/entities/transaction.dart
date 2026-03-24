import 'transaction_type.dart';

/// Model chuẩn theo schema Firestore collection `transactions`.
class Transaction {
  const Transaction({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.type,
    required this.createdAt,
    required this.createdBy,
  });

  final String id;
  final String productId;
  final int quantity;
  final TransactionType type;
  final DateTime createdAt;
  final String createdBy;
}

