import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'firebase_service.dart';
import '../../domain/entities/transaction_type.dart';

enum ReportType {
  /// CSV/PDF: productName, totalImport, totalExport, remainingStock
  inventoryBalance,

  /// CSV/PDF: remainingStock hiện tại; totalImport/totalExport = 0
  currentInventory,
}

enum ReportFormat {
  csv,
  pdf,
}

class _InventoryBalanceRow {
  _InventoryBalanceRow({
    required this.productId,
    required this.productName,
    required this.totalImport,
    required this.totalExport,
    required this.remainingStock,
  });

  final String productId;
  final String productName;
  final int totalImport;
  final int totalExport;
  final int remainingStock;
}

class ReportService {
  ReportService();

  final _db = FirebaseService.firestore;

  /// Export báo cáo theo format (CSV hoặc PDF).
  Future<void> exportReport({
    required ReportType reportType,
    required ReportFormat format,
    required DateTime from,
    required DateTime to,
  }) async {
    if (to.isBefore(from)) {
      throw ArgumentError('Date range không hợp lệ: `to` < `from`.');
    }

    final safeFrom = DateTime(from.year, from.month, from.day);
    final safeTo = DateTime(to.year, to.month, to.day, 23, 59, 59);

    if (format == ReportFormat.csv) {
      final csv = await buildInventoryBalanceCsv(
        reportType: reportType,
        from: safeFrom,
        to: safeTo,
      );
      final bytes = utf8.encode(csv);
      final xFile = XFile.fromData(
        Uint8List.fromList(bytes),
        mimeType: 'text/csv',
        name: 'report_${reportType.name}_${safeFrom.millisecondsSinceEpoch}_${safeTo.millisecondsSinceEpoch}.csv',
      );
      await Share.shareXFiles([xFile], text: 'Báo cáo tồn kho');
      return;
    }

    final pdfBytes = await buildInventoryBalancePdfBytes(
      reportType: reportType,
      from: safeFrom,
      to: safeTo,
    );
    final xFile = XFile.fromData(
      pdfBytes,
      mimeType: 'application/pdf',
      name: 'report_${reportType.name}_${safeFrom.millisecondsSinceEpoch}_${safeTo.millisecondsSinceEpoch}.pdf',
    );
    await Share.shareXFiles([xFile], text: 'Báo cáo tồn kho');
  }

  Future<String> buildInventoryBalanceCsv({
    required ReportType reportType,
    required DateTime from,
    required DateTime to,
  }) async {
    final rows = await _buildInventoryBalanceRows(
      reportType: reportType,
      from: from,
      to: to,
    );

    final buffer = StringBuffer()
      ..writeln('productName,totalImport,totalExport,remainingStock');

    for (final r in rows) {
      buffer.writeln([
        _escapeCsv(r.productName),
        r.totalImport,
        r.totalExport,
        r.remainingStock,
      ].join(','));
    }
    return buffer.toString();
  }

  Future<Uint8List> buildInventoryBalancePdfBytes({
    required ReportType reportType,
    required DateTime from,
    required DateTime to,
  }) async {
    final rows = await _buildInventoryBalanceRows(
      reportType: reportType,
      from: from,
      to: to,
    );

    final totalImport = rows.fold<int>(0, (a, b) => a + b.totalImport);
    final totalExport = rows.fold<int>(0, (a, b) => a + b.totalExport);
    final remainingStockSum =
        rows.fold<int>(0, (a, b) => a + b.remainingStock);

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Báo cáo tồn kho - QLKHO',
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            reportType == ReportType.inventoryBalance
                ? 'Khoảng thời gian: ${from.day}/${from.month}/${from.year} - ${to.day}/${to.month}/${to.year}'
                : 'Tồn kho hiện tại',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: const {
              0: pw.FixedColumnWidth(170),
              1: pw.FixedColumnWidth(65),
              2: pw.FixedColumnWidth(65),
              3: pw.FixedColumnWidth(80),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColors.grey300,
                ),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      'Tên sản phẩm',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      'Nhập',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      'Xuất',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      'Tồn',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ],
              ),
              ...rows.map(
                (r) => pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(r.productName),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text('${r.totalImport}'),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text('${r.totalExport}'),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text('${r.remainingStock}'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Tổng hợp',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Tổng nhập: $totalImport'),
          pw.Text('Tổng xuất: $totalExport'),
          pw.Text('Tổng tồn (sum): $remainingStockSum'),
        ],
      ),
    );

    return doc.save();
  }

  Future<List<_InventoryBalanceRow>> _buildInventoryBalanceRows({
    required ReportType reportType,
    required DateTime from,
    required DateTime to,
  }) async {
    final productsSnap = await _db.collection('products').get();
    final products = <String, Map<String, dynamic>>{};
    for (final d in productsSnap.docs) {
      final data = d.data();
      products[d.id] = {
        'productName': (data['name'] ?? '').toString(),
        'remainingStock': (data['stock'] as num?)?.toInt() ?? 0,
      };
    }

    final totalsByProduct = <String, Map<String, int>>{};
    if (reportType == ReportType.inventoryBalance) {
      Query<Map<String, dynamic>> q = _db.collection('transactions');
      q = q.where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(from),
      ).where(
        'createdAt',
        isLessThanOrEqualTo: Timestamp.fromDate(to),
      );

      final txSnap = await q.get();
      for (final d in txSnap.docs) {
        final data = d.data();
        final productId = (data['productId'] ?? '').toString();
        if (productId.isEmpty) continue;

        final type = (data['type'] ?? '').toString().fromFirestore();
        final qty = (data['quantity'] as num?)?.toInt() ?? 0;

        final entry = totalsByProduct.putIfAbsent(
          productId,
          () => {'import': 0, 'export': 0},
        );

        if (type == TransactionType.import) {
          entry['import'] = entry['import']! + qty;
        } else {
          entry['export'] = entry['export']! + qty;
        }
      }
    }

    final rows = <_InventoryBalanceRow>[];
    for (final p in products.entries) {
      final productId = p.key;
      final productName = (p.value['productName'] ?? '').toString();
      final remainingStock = (p.value['remainingStock'] ?? 0) as int;
      final totals = totalsByProduct[productId];
      rows.add(
        _InventoryBalanceRow(
          productId: productId,
          productName: productName.isNotEmpty ? productName : productId,
          totalImport: totals?['import'] ?? 0,
          totalExport: totals?['export'] ?? 0,
          remainingStock: remainingStock,
        ),
      );
    }

    // Sắp xếp để UI/CSV dễ đọc.
    rows.sort((a, b) => a.productName.compareTo(b.productName));
    return rows;
  }

  /// CSV tồn kho hiện tại.
  Future<String> buildInventoryCsv() async {
    final snap = await _db.collection('products').get();
    final buffer = StringBuffer()
      ..writeln(
        'id,name,qrCode,price,stock,minimumStock,createdAt',
      );
    for (final d in snap.docs) {
      final data = d.data();
      final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
      buffer.writeln([
        d.id,
        data['name'] ?? '',
        data['qrCode'] ?? '',
        (data['price'] as num?)?.toString() ?? '0',
        (data['stock'] as num?)?.toInt() ?? 0,
        (data['minimumStock'] as num?)?.toInt() ?? 0,
        createdAt?.toIso8601String() ?? '',
      ].map(_escapeCsv).join(','));
    }
    return buffer.toString();
  }

  /// CSV giao dịch trong khoảng thời gian (mặc định: toàn bộ).
  Future<String> buildTransactionsCsv({
    DateTime? from,
    DateTime? to,
  }) async {
    Query<Map<String, dynamic>> q = _db.collection('transactions');
    if (from != null) {
      q = q.where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(from),
      );
    }
    if (to != null) {
      q = q.where(
        'createdAt',
        isLessThanOrEqualTo: Timestamp.fromDate(to),
      );
    }
    q = q.orderBy('createdAt');

    final snap = await q.get();
    final buffer = StringBuffer()
      ..writeln('id,productId,type,quantity,createdBy,createdAt');
    for (final d in snap.docs) {
      final data = d.data();
      final ts = (data['createdAt'] as Timestamp?)?.toDate();
      buffer.writeln([
        d.id,
        data['productId'] ?? '',
        data['type'] ?? '',
        (data['quantity'] as num?)?.toInt() ?? 0,
        data['createdBy'] ?? '',
        ts?.toIso8601String() ?? '',
      ].map(_escapeCsv).join(','));
    }
    return buffer.toString();
  }

  String _escapeCsv(Object? value) {
    final s = value?.toString() ?? '';
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }
}

