import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/transaction_status.dart';
import '../../domain/entities/transaction_type.dart';
import 'firebase_service.dart';

class TransactionDetails {
  TransactionDetails({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productQr,
    required this.type,
    required this.status,
    required this.quantity,
    required this.createdBy,
    required this.userDisplay,
    required this.timestamp,
    this.approvedBy,
  });

  final String id;
  final String productId;
  final String productName;
  final String productQr;
  final TransactionType type;
  final TransactionStatus status;
  final int quantity;
  final String createdBy;
  final String userDisplay;
  final DateTime timestamp;
  final String? approvedBy;
}

class LowStockItem {
  LowStockItem({
    required this.productId,
    required this.name,
    required this.sku,
    required this.stock,
    required this.minimumStock,
  });

  final String productId;
  final String name;
  final String sku;
  final int stock;
  final int minimumStock;
}

class SmartReorderSuggestion {
  SmartReorderSuggestion({
    required this.productId,
    required this.name,
    required this.sku,
    required this.stock,
    required this.averageDailyUsage,
    required this.suggestedQuantity,
  });

  final String productId;
  final String name;
  final String sku;
  final int stock;
  final double averageDailyUsage;
  final int suggestedQuantity;
}

/// Trang transaction (dùng cho pagination UI).
class TransactionPage {
  TransactionPage({required this.items, required this.lastDoc});

  final List<TransactionDetails> items;
  final QueryDocumentSnapshot<Map<String, dynamic>>? lastDoc;
}

/// Kết quả cập nhật tồn kho (nhập/xuất) — không throw cho lỗi nghiệp vụ.
class ApplyInventoryResult {
  const ApplyInventoryResult._({
    required this.success,
    this.newStock,
    this.transactionId,
    this.errorMessage,
  });

  final bool success;
  final int? newStock;
  final String? transactionId;
  final String? errorMessage;

  factory ApplyInventoryResult.ok({
    required int newStock,
    required String transactionId,
  }) {
    return ApplyInventoryResult._(
      success: true,
      newStock: newStock,
      transactionId: transactionId,
    );
  }

  factory ApplyInventoryResult.fail(String message) {
    return ApplyInventoryResult._(success: false, errorMessage: message);
  }
}

class ReviewTransactionResult {
  const ReviewTransactionResult._({required this.success, this.errorMessage});

  final bool success;
  final String? errorMessage;

  factory ReviewTransactionResult.ok() =>
      const ReviewTransactionResult._(success: true);

  factory ReviewTransactionResult.fail(String message) =>
      ReviewTransactionResult._(success: false, errorMessage: message);
}

/// Lỗi nghiệp vụ bên trong transaction — abort commit, không ghi Firestore.
class _InventoryApplyAbort implements Exception {
  _InventoryApplyAbort(this.userMessage);
  final String userMessage;

  @override
  String toString() => userMessage;
}

class InventoryService {
  InventoryService([FirebaseFirestore? firestore])
    : _db = firestore ?? FirebaseService.firestore;

  final FirebaseFirestore _db;

  static const int _defaultMaxTransactionAttempts = 5;

  Future<ApplyInventoryResult> createPendingTransaction({
    required String productId,
    required TransactionType type,
    required int quantity,
    required String createdBy,
    DateTime? timestamp,
  }) async {
    final trimmedProductId = productId.trim();
    if (trimmedProductId.isEmpty) {
      return ApplyInventoryResult.fail('Mã sản phẩm không hợp lệ.');
    }
    if (quantity <= 0) {
      return ApplyInventoryResult.fail('Số lượng phải lớn hơn 0.');
    }
    if (createdBy.trim().isEmpty) {
      return ApplyInventoryResult.fail('Người thực hiện không hợp lệ.');
    }

    final ts = timestamp ?? DateTime.now();
    final productSnap = await _db
        .collection('products')
        .doc(trimmedProductId)
        .get();
    final data = productSnap.data();
    if (data == null) {
      return ApplyInventoryResult.fail('Sản phẩm không tồn tại.');
    }

    final txDocRef = _db.collection('transactions').doc();
    final productName = (data['name'] ?? '').toString();
    final productQr = (data['qrCode'] ?? '').toString();
    final currentStock = (data['stock'] as num?)?.toInt() ?? 0;

    await txDocRef.set({
      'id': txDocRef.id,
      'productId': trimmedProductId,
      'productName': productName.isNotEmpty ? productName : trimmedProductId,
      'productQr': productQr,
      'quantity': quantity,
      'type': type.toFirestore(),
      'status': TransactionStatus.pending.toFirestore(),
      'createdAt': Timestamp.fromDate(ts),
      'createdBy': createdBy,
      'timestamp': Timestamp.fromDate(ts),
      'userId': createdBy,
    });

    return ApplyInventoryResult.ok(
      newStock: currentStock,
      transactionId: txDocRef.id,
    );
  }

  Future<ReviewTransactionResult> approveTransaction({
    required String transactionId,
    required String approvedBy,
  }) async {
    try {
      await _db.runTransaction((tx) async {
        final txRef = _db.collection('transactions').doc(transactionId);
        final txSnap = await tx.get(txRef);
        final txData = txSnap.data();
        if (txData == null) {
          throw _InventoryApplyAbort('Không tìm thấy giao dịch.');
        }

        final status = (txData['status'] ?? 'PENDING')
            .toString()
            .toTransactionStatus();
        if (status != TransactionStatus.pending) {
          throw _InventoryApplyAbort('Giao dịch đã được xử lý trước đó.');
        }

        final productId = (txData['productId'] ?? '').toString();
        final qty = (txData['quantity'] as num?)?.toInt() ?? 0;
        final type = (txData['type'] ?? '').toString().fromFirestore();
        final productRef = _db.collection('products').doc(productId);
        final productSnap = await tx.get(productRef);
        final product = productSnap.data();
        if (product == null) {
          throw _InventoryApplyAbort('Sản phẩm không tồn tại.');
        }
        final currentStock = (product['stock'] as num?)?.toInt() ?? 0;
        if (type == TransactionType.export && currentStock < qty) {
          throw _InventoryApplyAbort(
            'Không đủ tồn kho để duyệt xuất (còn $currentStock, cần $qty).',
          );
        }
        final nextStock = type == TransactionType.import
            ? currentStock + qty
            : currentStock - qty;

        tx.update(productRef, {'stock': nextStock, 'quantity': nextStock});
        tx.update(txRef, {
          'status': TransactionStatus.approved.toFirestore(),
          'approvedBy': approvedBy,
          'approvedAt': FieldValue.serverTimestamp(),
        });
      });
      return ReviewTransactionResult.ok();
    } on _InventoryApplyAbort catch (e) {
      return ReviewTransactionResult.fail(e.userMessage);
    } catch (_) {
      return ReviewTransactionResult.fail('Không thể duyệt giao dịch.');
    }
  }

  Future<ReviewTransactionResult> rejectTransaction({
    required String transactionId,
    required String approvedBy,
  }) async {
    try {
      await _db.collection('transactions').doc(transactionId).update({
        'status': TransactionStatus.rejected.toFirestore(),
        'approvedBy': approvedBy,
        'approvedAt': FieldValue.serverTimestamp(),
      });
      return ReviewTransactionResult.ok();
    } catch (_) {
      return ReviewTransactionResult.fail('Không thể từ chối giao dịch.');
    }
  }

  Stream<List<TransactionDetails>> watchPendingTransactions() {
    final userCache = <String, String>{};
    return _db
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .asyncMap((snap) async {
          final results = <TransactionDetails>[];
          for (final d in snap.docs) {
            final data = d.data();
            final status = (data['status'] ?? 'PENDING')
                .toString()
                .toTransactionStatus();
            if (status != TransactionStatus.pending) continue;
            final createdBy = (data['createdBy'] ?? '').toString();
            final userDisplay = await _resolveUserDisplay(
              createdBy,
              cache: userCache,
            );
            results.add(
              TransactionDetails(
                id: d.id,
                productId: (data['productId'] ?? '').toString(),
                productName: (data['productName'] ?? '').toString(),
                productQr: (data['productQr'] ?? '').toString(),
                type: (data['type'] ?? '').toString().fromFirestore(),
                status: status,
                quantity: (data['quantity'] as num?)?.toInt() ?? 0,
                createdBy: createdBy,
                userDisplay: userDisplay,
                timestamp:
                    (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.fromMillisecondsSinceEpoch(0),
                approvedBy: (data['approvedBy'] as String?),
              ),
            );
          }
          return results;
        });
  }

  Stream<List<TransactionDetails>> watchReviewedTransactions({int limit = 50}) {
    final userCache = <String, String>{};
    return _db
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .asyncMap((snap) async {
          final results = <TransactionDetails>[];
          for (final d in snap.docs) {
            final data = d.data();
            final status = (data['status'] ?? 'PENDING')
                .toString()
                .toTransactionStatus();
            if (status == TransactionStatus.pending) continue;

            final createdBy = (data['createdBy'] ?? '').toString();
            final userDisplay = await _resolveUserDisplay(
              createdBy,
              cache: userCache,
            );
            results.add(
              TransactionDetails(
                id: d.id,
                productId: (data['productId'] ?? '').toString(),
                productName: (data['productName'] ?? '').toString(),
                productQr: (data['productQr'] ?? '').toString(),
                type: (data['type'] ?? '').toString().fromFirestore(),
                status: status,
                quantity: (data['quantity'] as num?)?.toInt() ?? 0,
                createdBy: createdBy,
                userDisplay: userDisplay,
                timestamp:
                    (data['approvedAt'] as Timestamp?)?.toDate() ??
                    (data['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime.fromMillisecondsSinceEpoch(0),
                approvedBy: (data['approvedBy'] as String?),
              ),
            );
          }
          return results;
        });
  }

  /// Cập nhật tồn kho + tạo bản ghi transaction trong **một** Firestore transaction.
  ///
  /// - Chỉ đọc/ghi trong callback [Transaction] (an toàn khi retry).
  /// - ID document `transactions` tạo **trong** callback để mỗi lần thử có ref nhất quán với commit.
  /// - IMPORT: `stock += quantity`
  /// - EXPORT: `stock -= quantity` (không cho vượt tồn)
  Future<ApplyInventoryResult> applyInventoryDelta({
    required String productId,
    required TransactionType type,
    required int quantity,
    required String createdBy,
    DateTime? timestamp,
    int maxTransactionAttempts = _defaultMaxTransactionAttempts,
  }) async {
    final trimmedProductId = productId.trim();
    if (trimmedProductId.isEmpty) {
      return ApplyInventoryResult.fail('Mã sản phẩm không hợp lệ.');
    }
    if (quantity <= 0) {
      return ApplyInventoryResult.fail('Số lượng phải lớn hơn 0.');
    }
    if (createdBy.trim().isEmpty) {
      return ApplyInventoryResult.fail('Người thực hiện không hợp lệ.');
    }

    final ts = timestamp ?? DateTime.now();
    final productRef = _db.collection('products').doc(trimmedProductId);

    try {
      final outcome = await _db.runTransaction<(int, String)>((tx) async {
        final productSnap = await tx.get(productRef);
        final productData = productSnap.data();
        if (productData == null) {
          throw _InventoryApplyAbort('Sản phẩm không tồn tại.');
        }

        final currentStock = (productData['stock'] as num?)?.toInt() ?? 0;
        final productName = (productData['name'] ?? '').toString();
        final productQr = (productData['qrCode'] ?? '').toString();
        final safeProductName = productName.isNotEmpty
            ? productName
            : trimmedProductId;

        if (type == TransactionType.export) {
          if (currentStock < quantity) {
            throw _InventoryApplyAbort(
              'Tồn kho không đủ (còn $currentStock, cần xuất $quantity).',
            );
          }
        }

        final nextStock = type == TransactionType.import
            ? currentStock + quantity
            : currentStock - quantity;

        final txDocRef = _db.collection('transactions').doc();

        if (kDebugMode) {
          debugPrint(
            '[InventoryService] transaction '
            'productId=$trimmedProductId type=${type.name} '
            'qty=$quantity currentStock=$currentStock -> nextStock=$nextStock '
            'txDoc=${txDocRef.id}',
          );
        }

        tx.update(productRef, {'stock': nextStock, 'quantity': nextStock});
        tx.set(txDocRef, {
          'id': txDocRef.id,
          'productId': trimmedProductId,
          'productName': safeProductName,
          'productQr': productQr,
          'quantity': quantity,
          'type': type.toFirestore(),
          'createdAt': Timestamp.fromDate(ts),
          'createdBy': createdBy,
          'timestamp': Timestamp.fromDate(ts),
          'userId': createdBy,
        });

        return (nextStock, txDocRef.id);
      }, maxAttempts: maxTransactionAttempts);

      return ApplyInventoryResult.ok(
        newStock: outcome.$1,
        transactionId: outcome.$2,
      );
    } on _InventoryApplyAbort catch (e) {
      return ApplyInventoryResult.fail(e.userMessage);
    } on FirebaseException catch (e, st) {
      if (kDebugMode) {
        debugPrint('[InventoryService] FirebaseException: $e\n$st');
      }
      return ApplyInventoryResult.fail(
        'Không thể cập nhật tồn kho. Vui lòng thử lại.',
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[InventoryService] applyInventoryDelta: $e\n$st');
      }
      return ApplyInventoryResult.fail(
        'Không thể cập nhật tồn kho. Vui lòng thử lại.',
      );
    }
  }

  /// Lấy stream transaction kèm thông tin sản phẩm & user cho màn lịch sử.
  Stream<TransactionPage> watchTransactionsPage({
    required DateTime from,
    int limit = 50,
  }) async* {
    final txStream = _db
        .collection('transactions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots();

    // Cache theo user trong scope stream để giảm reads.
    final userCache = <String, String>{};

    await for (final snap in txStream) {
      final results = <TransactionDetails>[];
      for (final d in snap.docs) {
        final data = d.data();
        final productId = (data['productId'] ?? '').toString();
        final productName = (data['productName'] ?? '').toString();
        final productQr = (data['productQr'] ?? '').toString();
        final safeProductName = productName.isNotEmpty
            ? productName
            : productId;
        final createdBy = (data['createdBy'] ?? '').toString();
        final type = (data['type'] ?? '').toString().fromFirestore();
        final qty = (data['quantity'] as num?)?.toInt() ?? 0;
        final ts =
            (data['createdAt'] as Timestamp?)?.toDate() ??
            DateTime.fromMillisecondsSinceEpoch(0);

        final userDisplay = await _resolveUserDisplay(
          createdBy,
          cache: userCache,
        );

        results.add(
          TransactionDetails(
            id: d.id,
            productId: productId,
            productName: safeProductName,
            productQr: productQr,
            type: type,
            status: (data['status'] ?? 'APPROVED')
                .toString()
                .toTransactionStatus(),
            quantity: qty,
            createdBy: createdBy,
            userDisplay: userDisplay,
            timestamp: ts,
            approvedBy: (data['approvedBy'] as String?),
          ),
        );
      }
      yield TransactionPage(
        items: results,
        lastDoc: snap.docs.isNotEmpty ? snap.docs.last : null,
      );
    }
  }

  /// Fetch trang tiếp theo (pagination) để không stream toàn bộ lịch sử.
  Future<TransactionPage> fetchTransactionsPage({
    required DateTime from,
    required int limit,
    QueryDocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> q = _db
        .collection('transactions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      q = q.startAfterDocument(startAfter);
    }

    final snap = await q.get();

    final userCache = <String, String>{};
    final results = <TransactionDetails>[];

    for (final d in snap.docs) {
      final data = d.data();
      final productId = (data['productId'] ?? '').toString();
      final productName = (data['productName'] ?? '').toString();
      final productQr = (data['productQr'] ?? '').toString();
      final safeProductName = productName.isNotEmpty ? productName : productId;
      final createdBy = (data['createdBy'] ?? '').toString();
      final type = (data['type'] ?? '').toString().fromFirestore();
      final qty = (data['quantity'] as num?)?.toInt() ?? 0;
      final ts =
          (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);

      final userDisplay = await _resolveUserDisplay(
        createdBy,
        cache: userCache,
      );

      results.add(
        TransactionDetails(
          id: d.id,
          productId: productId,
          productName: safeProductName,
          productQr: productQr,
          type: type,
          status: (data['status'] ?? 'APPROVED')
              .toString()
              .toTransactionStatus(),
          quantity: qty,
          createdBy: createdBy,
          userDisplay: userDisplay,
          timestamp: ts,
          approvedBy: (data['approvedBy'] as String?),
        ),
      );
    }

    return TransactionPage(
      items: results,
      lastDoc: snap.docs.isNotEmpty ? snap.docs.last : null,
    );
  }

  Future<String> _resolveUserDisplay(
    String userId, {
    required Map<String, String> cache,
  }) async {
    if (userId.isEmpty) return 'N/A';
    if (userId == 'anonymous') return 'anonymous';
    final cached = cache[userId];
    if (cached != null) return cached;
    final doc = await _db.collection('users').doc(userId).get();
    final data = doc.data();
    final name = (data?['name'] ?? '').toString();
    final email = (data?['email'] ?? '').toString();
    final display = name.isNotEmpty
        ? '$name ($email)'
        : (email.isNotEmpty ? email : userId);
    cache[userId] = display;
    return display;
  }

  /// Sản phẩm tồn kho thấp (stock < minimumStock, minimumStock > 0).
  Future<List<LowStockItem>> fetchLowStockItems() async {
    final snap = await _db.collection('products').get();
    final results = <LowStockItem>[];
    for (final d in snap.docs) {
      final data = d.data();
      final stock = (data['stock'] as num?)?.toInt() ?? 0;
      final minStock = (data['minimumStock'] as num?)?.toInt() ?? 0;
      if (minStock > 0 && stock < minStock) {
        results.add(
          LowStockItem(
            productId: d.id,
            name: (data['name'] ?? '').toString(),
            sku: (data['sku'] ?? '').toString(),
            stock: stock,
            minimumStock: minStock,
          ),
        );
      }
    }
    return results;
  }

  /// Gợi ý đặt hàng lại dựa trên xuất kho 30 ngày gần nhất.
  Future<List<SmartReorderSuggestion>> fetchSmartReorderSuggestions() async {
    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 30));

    final txSnap = await _db
        .collection('transactions')
        .where('type', isEqualTo: TransactionType.export.toFirestore())
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .get();

    final exportsByProduct = <String, int>{};
    for (final d in txSnap.docs) {
      final data = d.data();
      final productId = (data['productId'] ?? '').toString();
      final qty = (data['quantity'] as num?)?.toInt() ?? 0;
      if (productId.isEmpty) continue;
      exportsByProduct[productId] = (exportsByProduct[productId] ?? 0) + qty;
    }

    if (exportsByProduct.isEmpty) return [];

    final productsSnap = await _db.collection('products').get();
    final suggestions = <SmartReorderSuggestion>[];

    for (final d in productsSnap.docs) {
      final data = d.data();
      final productId = d.id;
      final totalExportsLast30 = exportsByProduct[productId] ?? 0;
      if (totalExportsLast30 == 0) continue;
      final stock = (data['stock'] as num?)?.toInt() ?? 0;
      final avgDailyUsage = totalExportsLast30 / 30.0;
      final threshold = avgDailyUsage * 7; // đủ cho 7 ngày
      if (stock < threshold) {
        final suggested = (threshold * 2 - stock)
            .ceil(); // muốn đủ khoảng 2 tuần
        suggestions.add(
          SmartReorderSuggestion(
            productId: productId,
            name: (data['name'] ?? '').toString(),
            sku: (data['sku'] ?? '').toString(),
            stock: stock,
            averageDailyUsage: avgDailyUsage,
            suggestedQuantity: suggested > 0 ? suggested : 0,
          ),
        );
      }
    }

    // Sắp xếp theo suggestedQuantity giảm dần.
    suggestions.sort(
      (a, b) => b.suggestedQuantity.compareTo(a.suggestedQuantity),
    );
    return suggestions;
  }
}
