import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'firebase_service.dart';

/// Service to generate PDF inventory reports.
class InventoryReportService {
  InventoryReportService();

  final _db = FirebaseService.firestore;

  Future<void> generateAndSharePdf() async {
    final doc = pw.Document();
    final productsSnap = await _db.collection('products').get();
    final now = DateTime.now();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Báo cáo tồn kho - QLKHO',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Ngày: ${now.day}/${now.month}/${now.year} ${now.hour}:${now.minute}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text('Tên', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text('SKU', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text('Tồn kho', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text('Tối thiểu', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                ],
              ),
              ...productsSnap.docs.map((d) {
                final data = d.data();
                return pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text((data['name'] ?? '').toString()),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text((data['sku'] ?? '').toString()),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text('${(data['stock'] as num?) ?? 0}'),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text('${(data['minimumStock'] as num?) ?? 0}'),
                    ),
                  ],
                );
              }),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Tổng: ${productsSnap.docs.length} sản phẩm',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      name: 'inventory_report_${now.millisecondsSinceEpoch}.pdf',
    );
  }

  Future<Uint8List> buildPdfBytes() async {
    final doc = pw.Document();
    final productsSnap = await _db.collection('products').get();
    final now = DateTime.now();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text('Báo cáo tồn kho - ${now.day}/${now.month}/${now.year}'),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(),
            children: [
              pw.TableRow(
                children: [
                  pw.Text('Tên'),
                  pw.Text('SKU'),
                  pw.Text('Tồn kho'),
                ],
              ),
              ...productsSnap.docs.take(50).map((d) {
                final data = d.data();
                return pw.TableRow(
                  children: [
                    pw.Text((data['name'] ?? '').toString()),
                    pw.Text((data['sku'] ?? '').toString()),
                    pw.Text('${(data['stock'] as num?) ?? 0}'),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }
}
