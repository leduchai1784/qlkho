import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

class ProductQrGeneratorScreen extends StatefulWidget {
  const ProductQrGeneratorScreen({super.key});

  @override
  State<ProductQrGeneratorScreen> createState() =>
      _ProductQrGeneratorScreenState();
}

class _ProductQrGeneratorScreenState extends State<ProductQrGeneratorScreen> {
  final _controller = TextEditingController();
  String? _data;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _shareQr() async {
    if (_data == null || _data!.isEmpty) return;
    final painter = QrPainter(
      data: _data!,
      version: QrVersions.auto,
      gapless: true,
    );
    final image =
        await painter.toImageData(800, format: ui.ImageByteFormat.png);
    if (image == null) return;
    final bytes = image.buffer.asUint8List();
    final xFile = XFile.fromData(
      bytes,
      mimeType: 'image/png',
      name: 'product_qr.png',
    );
    await Share.shareXFiles([xFile], text: 'QR sản phẩm');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tạo QR sản phẩm'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'Nhập SKU hoặc ID sản phẩm',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (value) =>
                  setState(() => _data = value.trim().isEmpty ? null : value),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                setState(() {
                  _data = _controller.text.trim().isEmpty
                      ? null
                      : _controller.text.trim();
                });
              },
              child: const Text('Tạo QR'),
            ),
            const SizedBox(height: 24),
            if (_data != null) ...[
              Center(
                child: QrImageView(
                  data: _data!,
                  size: 220,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Dữ liệu QR: $_data',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _shareQr,
                    icon: const Icon(Icons.share),
                    label: const Text('Chia sẻ QR'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

