import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

import '../../core/services/firebase_service.dart';
import '../../domain/entities/transaction_type.dart';
import '../../presentation/providers/core_providers.dart';

/// Full flow:
/// Scan QR -> lookup product by `products.qrCode` -> input qty ->
/// choose IMPORT/EXPORT -> apply inventory atomically via InventoryService.
class InventoryScanScreen extends ConsumerStatefulWidget {
  const InventoryScanScreen({super.key});

  @override
  ConsumerState<InventoryScanScreen> createState() =>
      _InventoryScanScreenState();
}

class _InventoryScanScreenState extends ConsumerState<InventoryScanScreen> {
  final _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  bool _isProcessing = false;
  bool _isScannerRunning = true;
  String? _lastQr;

  @override
  void initState() {
    super.initState();
    _scannerController.start();
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _restartScanner() async {
    if (_isScannerRunning) return;
    await _scannerController.start();
    _isScannerRunning = true;
  }

  Future<void> _stopScanner() async {
    if (!_isScannerRunning) return;
    await _scannerController.stop();
    _isScannerRunning = false;
  }

  Future<void> _onQrDetected(String rawQr) async {
    if (_isProcessing) return;
    final qr = rawQr.trim();
    if (qr.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _lastQr = qr;
    });

    await _stopScanner();

    try {
      final products = FirebaseService.firestore.collection('products');
      DocumentSnapshot<Map<String, dynamic>>? productDoc;

      // 1) Ưu tiên tìm theo product_id (doc id).
      final byId = await products.doc(qr).get();
      if (byId.exists) {
        productDoc = byId;
      } else {
        // 2) Fallback theo qrCode.
        final byQrCode = await products
            .where('qrCode', isEqualTo: qr)
            .limit(1)
            .get();
        if (byQrCode.docs.isNotEmpty) {
          productDoc = byQrCode.docs.first;
        } else {
          // 3) Fallback theo qr_code.
          final byQrCodeLegacy = await products
              .where('qr_code', isEqualTo: qr)
              .limit(1)
              .get();
          if (byQrCodeLegacy.docs.isNotEmpty) {
            productDoc = byQrCodeLegacy.docs.first;
          }
        }
      }

      if (productDoc == null || !productDoc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không tìm thấy sản phẩm (theo product_id/qrCode).'),
          ),
        );
        return;
      }

      final matchedDoc = productDoc;
      final data = matchedDoc.data() ?? <String, dynamic>{};

      final productName = (data['name'] ?? '').toString();
      final sku = (data['sku'] ?? '').toString();
      final productQr = ((data['qrCode'] ?? data['qr_code']) ?? '').toString();
      final stock = ((data['quantity'] ?? data['stock']) as num?)?.toInt() ?? 0;
      final minStock = (data['minimumStock'] as num?)?.toInt() ?? 0;

      final inventoryService = ref.read(inventoryServiceProvider);
      final authService = ref.read(authServiceProvider);
      final createdBy = authService.currentUser?.uid ?? 'anonymous';

      final qtyController = TextEditingController(text: '1');

      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          String? localError;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> apply(TransactionType type) async {
                final qty = int.tryParse(qtyController.text.trim());
                if (qty == null || qty <= 0) {
                  setDialogState(() => localError = 'Số lượng phải > 0.');
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Số lượng không hợp lệ.')),
                  );
                  return;
                }

                final result = await inventoryService.createPendingTransaction(
                  productId: matchedDoc.id,
                  type: type,
                  quantity: qty,
                  createdBy: createdBy,
                );
                if (!result.success) {
                  final msg =
                      result.errorMessage ?? 'Cập nhật tồn kho thất bại.';
                  setDialogState(() => localError = msg);
                  ScaffoldMessenger.of(
                    dialogContext,
                  ).showSnackBar(SnackBar(content: Text(msg)));
                  return;
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        type == TransactionType.import
                            ? 'Đã tạo phiếu nhập chờ duyệt (+$qty).'
                            : 'Đã tạo phiếu xuất chờ duyệt (-$qty).',
                      ),
                    ),
                  );
                }
                Navigator.of(dialogContext).pop(true);
              }

              return AlertDialog(
                title: const Text('Xác nhận thao tác tồn kho'),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        productName.isNotEmpty ? productName : 'Không có tên',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('SKU: $sku'),
                      const SizedBox(height: 4),
                      Text('QR: $productQr'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(label: Text('Tồn kho: $stock')),
                          if (minStock > 0) Chip(label: Text('Min: $minStock')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: qtyController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Số lượng',
                          errorText: localError,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                    child: const Text('Hủy'),
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.add),
                    onPressed: () => apply(TransactionType.import),
                    label: const Text('Nhập'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    icon: const Icon(Icons.remove),
                    onPressed: () => apply(TransactionType.export),
                    label: const Text('Xuất'),
                  ),
                ],
              );
            },
          );
        },
      );

      // If user confirmed or error occurred: restart scanner.
      // (selected is true when transaction succeeded; false when cancelled)
      qtyController.dispose();
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
      await _restartScanner();
    }
  }

  Future<void> _pickAndScanQrImage() async {
    if (_isProcessing) return;
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (!mounted || picked == null || picked.files.isEmpty) return;

      final file = picked.files.single;
      await _stopScanner();
      final bytes = file.bytes;
      final rawValue = bytes == null ? null : _decodeQrFromImageBytes(bytes);

      if (!mounted) return;
      if (rawValue == null || rawValue.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không phát hiện QR hợp lệ trong ảnh.')),
        );
        await _restartScanner();
        return;
      }
      await _onQrDetected(rawValue);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tải ảnh QR thất bại. Vui lòng thử ảnh khác.'),
        ),
      );
      await _restartScanner();
    }
  }

  String? _decodeQrFromImageBytes(Uint8List bytes) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      final rgba = decoded.getBytes(order: img.ChannelOrder.rgba);
      final pixels = Int32List(decoded.width * decoded.height);

      for (var i = 0; i < pixels.length; i++) {
        final base = i * 4;
        final r = rgba[base];
        final g = rgba[base + 1];
        final b = rgba[base + 2];
        pixels[i] = (0xFF << 24) | (r << 16) | (g << 8) | b;
      }

      final source = RGBLuminanceSource(decoded.width, decoded.height, pixels);
      final bitmap = BinaryBitmap(HybridBinarizer(source));
      final result = QRCodeReader().decode(bitmap);
      final text = result.text;
      return text.trim().isEmpty ? null : text.trim();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quét QR - Nhập/Xuất tồn kho'),
        actions: [
          IconButton(
            tooltip: 'Tải ảnh QR để quét',
            onPressed: _pickAndScanQrImage,
            icon: const Icon(Icons.upload_file),
          ),
          IconButton(
            tooltip: 'Tạm dừng / Tiếp tục',
            onPressed: () async {
              if (_isScannerRunning) {
                await _scannerController.stop();
                _isScannerRunning = false;
              } else {
                await _scannerController.start();
                _isScannerRunning = true;
              }
            },
            icon: Icon(_isScannerRunning ? Icons.pause : Icons.play_arrow),
          ),
          IconButton(
            tooltip: 'Bật/tắt đèn',
            onPressed: () => _scannerController.toggleTorch(),
            icon: const Icon(Icons.flash_on),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MobileScanner(
                          fit: BoxFit.cover,
                          controller: _scannerController,
                          onDetect: (capture) async {
                            if (_isProcessing) return;
                            final raw = capture.barcodes.isNotEmpty
                                ? capture.barcodes.first.rawValue
                                : null;
                            if (raw == null || raw.trim().isEmpty) return;
                            await _onQrDetected(raw);
                          },
                        ),
                        // Khung scan để người dùng dễ căn QR.
                        Center(
                          child: Container(
                            width: 260,
                            height: 260,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.9),
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _pickAndScanQrImage,
                icon: const Icon(Icons.upload_file),
                label: const Text('Tải file ảnh QR để quét'),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.qr_code_scanner),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lastQr == null ? 'Đưa QR vào khung để quét' : 'QR: $_lastQr',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_isProcessing) ...[
                      const SizedBox(width: 8),
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Hệ thống sẽ tự động xử lý khi tìm thấy QR trong Firestore.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
