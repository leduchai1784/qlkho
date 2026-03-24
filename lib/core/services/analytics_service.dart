import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_service.dart';
import '../../domain/entities/transaction_type.dart';

class MonthlySeries {
  MonthlySeries({required this.imports, required this.exports});

  final Map<int, int> imports;
  final Map<int, int> exports;
}

class TopProductEntry {
  TopProductEntry({
    required this.productId,
    required this.name,
    required this.sku,
    required this.value,
  });

  final String productId;
  final String name;
  final String sku;
  final int value;
}

class AnalyticsSnapshot {
  AnalyticsSnapshot({
    required this.totalImport,
    required this.totalExport,
    required this.monthlySeries,
    required this.topImports,
    required this.topExports,
    required this.pieTopProducts,
  });

  final int totalImport;
  final int totalExport;
  final MonthlySeries monthlySeries;
  final List<TopProductEntry> topImports;
  final List<TopProductEntry> topExports;
  /// Pie chart dùng danh sách sản phẩm xuất (hoặc nhập) top.
  final List<TopProductEntry> pieTopProducts;
}

class AnalyticsService {
  AnalyticsService();

  final _db = FirebaseService.firestore;

  Future<AnalyticsSnapshot> loadAnalytics() async {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year);

    final txSnap = await _db
        .collection('transactions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfYear))
        .get();

    final monthlyImports = <int, int>{};
    final monthlyExports = <int, int>{};

    final importsByProduct = <String, int>{};
    final exportsByProduct = <String, int>{};

    for (final d in txSnap.docs) {
      final data = d.data();
      final ts = data['createdAt'] as Timestamp?;
      if (ts == null) continue;

      final date = ts.toDate();
      final month = date.month;

      final type = (data['type'] ?? '').toString().fromFirestore();
      final qty = (data['quantity'] as num?)?.toInt() ?? 0;
      final productId = (data['productId'] ?? '').toString();

      if (type == TransactionType.import) {
        monthlyImports[month] = (monthlyImports[month] ?? 0) + qty;
        if (productId.isNotEmpty) {
          importsByProduct[productId] =
              (importsByProduct[productId] ?? 0) + qty;
        }
      } else {
        monthlyExports[month] = (monthlyExports[month] ?? 0) + qty;
        if (productId.isNotEmpty) {
          exportsByProduct[productId] =
              (exportsByProduct[productId] ?? 0) + qty;
        }
      }
    }

    final totalImport =
        monthlyImports.values.fold<int>(0, (a, b) => a + b);
    final totalExport =
        monthlyExports.values.fold<int>(0, (a, b) => a + b);

    List<TopProductEntry> buildTopByValue(
      Map<String, int> values,
      Map<String, Map<String, String>> nameById,
    ) {
      final entries = values.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return entries
          .take(5)
          .map((e) {
            final info = nameById[e.key] ?? const <String, String>{};
            return TopProductEntry(
              productId: e.key,
              name: info['name'] ?? e.key,
              sku: info['sku'] ?? '',
              value: e.value,
            );
          })
          .toList();
    }

    // Lấy top keys trước, rồi fetch product name/sku tối thiểu.
    final topImportKeys = importsByProduct.entries
        .toList()
        ..sort((a, b) => b.value.compareTo(a.value));
    final topExportKeys = exportsByProduct.entries
        .toList()
        ..sort((a, b) => b.value.compareTo(a.value));

    final neededProductIds = <String>{};
    for (final e in topImportKeys.take(5)) {
      neededProductIds.add(e.key);
    }
    for (final e in topExportKeys.take(5)) {
      neededProductIds.add(e.key);
    }

    final nameById = <String, Map<String, String>>{};
    if (neededProductIds.isNotEmpty) {
      final docs = await Future.wait(
        neededProductIds.map((id) => _db.collection('products').doc(id).get()),
      );
      for (final doc in docs) {
        if (!doc.exists) continue;
        final data = doc.data();
        nameById[doc.id] = {
          'name': (data?['name'] ?? '').toString(),
          'sku': (data?['sku'] ?? '').toString(),
        };
      }
    }

    final topImports = buildTopByValue(importsByProduct, nameById);
    final topExports = buildTopByValue(exportsByProduct, nameById);

    // Pie chart: dùng top export (trực quan nhất cho "top sản phẩm" trong báo cáo xuất).
    final pieTopProducts = topExports;

    return AnalyticsSnapshot(
      totalImport: totalImport,
      totalExport: totalExport,
      monthlySeries: MonthlySeries(
        imports: monthlyImports,
        exports: monthlyExports,
      ),
      topImports: topImports,
      topExports: topExports,
      pieTopProducts: pieTopProducts,
    );
  }
}

