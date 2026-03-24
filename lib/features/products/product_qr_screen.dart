import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/services/firebase_service.dart';

class ProductQrScreen extends StatefulWidget {
  const ProductQrScreen({super.key, required this.productId});

  final String productId;

  @override
  State<ProductQrScreen> createState() => _ProductQrScreenState();
}

class _ProductQrScreenState extends State<ProductQrScreen> {
  bool _isUploading = false;

  Future<void> _uploadQrImage({
    required BuildContext context,
    required String payload,
  }) async {
    if (_isUploading) return;
    setState(() => _isUploading = true);
    try {
      final painter = QrPainter(
        data: payload,
        version: QrVersions.auto,
        gapless: true,
      );
      final image = await painter.toImageData(1200, format: ui.ImageByteFormat.png);
      if (image == null) throw StateError('Không thể tạo ảnh QR.');
      final bytes = image.buffer.asUint8List();

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('product_qr')
          .child('${widget.productId}.png');
      await storageRef.putData(
        bytes,
        SettableMetadata(contentType: 'image/png'),
      );
      final url = await storageRef.getDownloadURL();
      await FirebaseService.firestore.collection('products').doc(widget.productId).set({
        'qrImageUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã tải ảnh QR lên Firebase Storage.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tải ảnh QR thất bại: $e')),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseService.firestore;
    return Scaffold(
      appBar: AppBar(title: const Text('QR sản phẩm')),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: db.collection('products').doc(widget.productId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Không tìm thấy sản phẩm'));
          }
          final data = snapshot.data!.data()!;
          final name = (data['name'] ?? '').toString();
          final payload = widget.productId;
          final qrImageUrl = (data['qrImageUrl'] ?? '').toString();

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 24),
                  QrImageView(
                    data: payload,
                    size: 240,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text('Dữ liệu QR (product_id): $payload'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _isUploading
                        ? null
                        : () => _uploadQrImage(
                              context: context,
                              payload: payload,
                            ),
                    icon: _isUploading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_upload_outlined),
                    label: Text(_isUploading ? 'Đang tải lên...' : 'Tải ảnh QR lên'),
                  ),
                  if (qrImageUrl.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'QR image URL đã lưu vào sản phẩm.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
