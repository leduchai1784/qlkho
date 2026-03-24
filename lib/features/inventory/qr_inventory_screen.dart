import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'qr_inventory_controller.dart';
import '../../domain/entities/transaction_type.dart';

/// Flow:
/// scan QR → fetch product from Firestore → show product info → enter quantity → update inventory
class QrInventoryScreen extends ConsumerStatefulWidget {
  const QrInventoryScreen({super.key});

  @override
  ConsumerState<QrInventoryScreen> createState() => _QrInventoryScreenState();
}

class _QrInventoryScreenState extends ConsumerState<QrInventoryScreen> {
  final _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _promptQuantityAndApply({required TransactionType type}) async {
    final state = ref.read(qrInventoryControllerProvider);
    final product = state.product;
    if (product == null) return;

    final qtyController = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();

    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: bottomInset + 16,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  type == TransactionType.import ? 'Nhập kho' : 'Xuất kho',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text('Sản phẩm: ${product.name}'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: qtyController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số lượng',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return 'Nhập số lượng > 0';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() != true) return;
                    Navigator.of(
                      context,
                    ).pop(int.parse(qtyController.text.trim()));
                  },
                  child: const Text('Xác nhận'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result == null) return;

    await ref
        .read(qrInventoryControllerProvider.notifier)
        .applyInventoryDelta(quantity: result, type: type);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(qrInventoryControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quét QR - Tồn kho'),
        actions: [
          IconButton(
            tooltip: state.isScanning ? 'Tạm dừng' : 'Tiếp tục',
            onPressed: () async {
              final next = !state.isScanning;
              ref
                  .read(qrInventoryControllerProvider.notifier)
                  .setScanning(next);
              if (next) {
                await _scannerController.start();
              } else {
                await _scannerController.stop();
              }
            },
            icon: Icon(state.isScanning ? Icons.pause : Icons.play_arrow),
          ),
          IconButton(
            tooltip: 'Bật/tắt đèn',
            onPressed: () => _scannerController.toggleTorch(),
            icon: const Icon(Icons.flash_on),
          ),
        ],
      ),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.2,
            child: ClipRect(
              clipBehavior: Clip.hardEdge,
              child: Stack(
                children: [
                  MobileScanner(
                    fit: BoxFit.contain,
                    controller: _scannerController,
                    onDetect: (capture) async {
                      if (!ref.read(qrInventoryControllerProvider).isScanning) {
                        return;
                      }
                      final raw = capture.barcodes.firstOrNull?.rawValue;
                      if (raw == null || raw.trim().isEmpty) return;

                      // Stop scanner while resolving product to avoid repeated triggers.
                      ref
                          .read(qrInventoryControllerProvider.notifier)
                          .setScanning(false);
                      await _scannerController.stop();

                      await ref
                          .read(qrInventoryControllerProvider.notifier)
                          .onQrDetected(raw);
                    },
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(Icons.qr_code_scanner),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.lastQr == null
                                    ? 'Đưa QR vào khung để quét'
                                    : 'QR: ${state.lastQr}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (state.isBusy) ...[
                              const SizedBox(width: 8),
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (state.error != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        state.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                if (state.product == null) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Chưa có sản phẩm. Hãy quét QR để tải thông tin từ Firestore.',
                  ),
                ] else ...[
                  _ProductInfoCard(
                    name: state.product!.name,
                    sku: state.product!.sku,
                    qrCode: state.product!.qrCode,
                    stock: state.product!.stock,
                    description: state.product!.description,
                    lastUpdatedStock: state.lastUpdatedStock,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: state.isBusy
                              ? null
                              : () => _promptQuantityAndApply(
                                  type: TransactionType.import,
                                ),
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('Nhập kho'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: state.isBusy
                              ? null
                              : () => _promptQuantityAndApply(
                                  type: TransactionType.export,
                                ),
                          icon: const Icon(Icons.remove_circle_outline),
                          label: const Text('Xuất kho'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      ref
                          .read(qrInventoryControllerProvider.notifier)
                          .setScanning(true);
                      await _scannerController.start();
                    },
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Quét QR khác'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductInfoCard extends StatelessWidget {
  const _ProductInfoCard({
    required this.name,
    required this.sku,
    required this.qrCode,
    required this.stock,
    required this.description,
    required this.lastUpdatedStock,
  });

  final String name;
  final String sku;
  final String qrCode;
  final int stock;
  final String description;
  final int? lastUpdatedStock;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _Chip(label: 'SKU', value: sku),
                _Chip(label: 'QR', value: qrCode),
                _Chip(label: 'Tồn kho', value: '$stock'),
                if (lastUpdatedStock != null)
                  _Chip(label: 'Cập nhật', value: '$lastUpdatedStock'),
              ],
            ),
            if (description.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(description),
            ],
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text('$label: $value'));
  }
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
