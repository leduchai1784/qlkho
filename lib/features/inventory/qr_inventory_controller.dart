import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/product.dart';
import '../../domain/entities/transaction_type.dart';
import '../../presentation/providers/core_providers.dart';

class QrInventoryState {
  const QrInventoryState({
    this.isScanning = true,
    this.lastQr,
    this.product,
    this.error,
    this.isBusy = false,
    this.lastUpdatedStock,
  });

  final bool isScanning;
  final String? lastQr;
  final Product? product;
  final String? error;
  final bool isBusy;
  final int? lastUpdatedStock;

  factory QrInventoryState.initial() => const QrInventoryState();

  QrInventoryState copyWith({
    bool? isScanning,
    String? lastQr,
    Product? product,
    String? error,
    bool? isBusy,
    int? lastUpdatedStock,
  }) {
    return QrInventoryState(
      isScanning: isScanning ?? this.isScanning,
      lastQr: lastQr ?? this.lastQr,
      product: product ?? this.product,
      error: error,
      isBusy: isBusy ?? this.isBusy,
      lastUpdatedStock: lastUpdatedStock ?? this.lastUpdatedStock,
    );
  }
}

class QrInventoryController extends StateNotifier<QrInventoryState> {
  QrInventoryController(this._ref) : super(QrInventoryState.initial());

  final Ref _ref;

  Future<void> onQrDetected(String rawQr) async {
    if (rawQr.trim().isEmpty) return;
    if (state.isBusy) return;
    state = state.copyWith(isBusy: true, error: null, lastQr: rawQr.trim());
    try {
      final repo = _ref.read(productRepositoryProvider);
      final product = await repo.getByQrCode(rawQr.trim());
      if (product == null) {
        state = state.copyWith(
          isBusy: false,
          product: null,
          error: 'Không tìm thấy sản phẩm theo QR.',
        );
        return;
      }
      state = state.copyWith(isBusy: false, product: product, error: null);
    } catch (e) {
      state = state.copyWith(isBusy: false, product: null, error: '$e');
    }
  }

  void setScanning(bool scanning) {
    state = state.copyWith(isScanning: scanning, error: null);
  }

  Future<void> applyInventoryDelta({
    required int quantity,
    required TransactionType type,
  }) async {
    final product = state.product;
    if (product == null) return;
    if (state.isBusy) return;
    state = state.copyWith(isBusy: true, error: null);
    try {
      if (quantity <= 0) {
        throw ArgumentError('quantity must be > 0');
      }

      final auth = _ref.read(authServiceProvider);
      final uid = auth.currentUser?.uid ?? 'anonymous';

      final inventoryService = _ref.read(inventoryServiceProvider);
      final result = await inventoryService.createPendingTransaction(
        productId: product.id,
        type: type,
        quantity: quantity,
        createdBy: uid,
      );

      if (!result.success) {
        state = state.copyWith(
          isBusy: false,
          error: result.errorMessage ?? 'Cập nhật tồn kho thất bại.',
        );
        return;
      }

      final refreshed = await _ref
          .read(productRepositoryProvider)
          .getByQrCode(product.qrCode);
      state = state.copyWith(
        isBusy: false,
        product: refreshed ?? product,
        lastUpdatedStock: refreshed?.stock ?? product.stock,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(isBusy: false, error: '$e');
    }
  }
}

final qrInventoryControllerProvider =
    StateNotifierProvider<QrInventoryController, QrInventoryState>((ref) {
      return QrInventoryController(ref);
    });
