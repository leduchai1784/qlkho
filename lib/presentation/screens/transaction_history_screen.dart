import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/services/inventory_service.dart';
import '../providers/core_providers.dart';
import '../widgets/transaction_table.dart';

enum _TxRange {
  today,
  week,
  month,
}

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  static const _pageSize = 30;

  _TxRange _range = _TxRange.today;
  bool _isLoadingMore = false;

  // Store extra pages loaded by pagination.
  final List<TransactionDetails> _extraItems = [];
  QueryDocumentSnapshot<Map<String, dynamic>>? _lastDoc;

  String? _streamTopId;

  DateTime _fromForRange(_TxRange range) {
    final now = DateTime.now();
    return switch (range) {
      _TxRange.today => DateTime(now.year, now.month, now.day),
      _TxRange.week => now.subtract(const Duration(days: 7)),
      _TxRange.month => now.subtract(const Duration(days: 30)),
    };
  }

  Future<void> _loadMore({
    required InventoryService inventoryService,
    required DateTime from,
  }) async {
    if (_isLoadingMore) return;
    if (_lastDoc == null) return;

    setState(() => _isLoadingMore = true);
    try {
      final page = await inventoryService.fetchTransactionsPage(
        from: from,
        limit: _pageSize,
        startAfter: _lastDoc,
      );

      setState(() {
        _extraItems.addAll(page.items);
        _lastDoc = page.lastDoc;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi tải thêm: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryService = ref.watch(inventoryServiceProvider);
    final from = _fromForRange(_range);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Lịch sử giao dịch',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              SegmentedButton<_TxRange>(
                segments: const [
                  ButtonSegment(value: _TxRange.today, label: Text('Hôm nay')),
                  ButtonSegment(value: _TxRange.week, label: Text('Tuần')),
                  ButtonSegment(value: _TxRange.month, label: Text('Tháng')),
                ],
                selected: {_range},
                onSelectionChanged: (v) {
                  if (v.isEmpty) return;
                  final next = v.first;
                  setState(() {
                    _range = next;
                    _extraItems.clear();
                    _lastDoc = null;
                    _streamTopId = null;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<TransactionPage>(
              stream: inventoryService.watchTransactionsPage(
                from: from,
                limit: _pageSize,
              ),
              builder: (context, snapshot) {
                final page = snapshot.data;
                if (snapshot.connectionState == ConnectionState.waiting ||
                    page == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                final topId =
                    page.items.isNotEmpty ? page.items.first.id : null;

                // Nếu stream đổi (thêm transaction mới), reset trang đã load.
                if (topId != _streamTopId) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() {
                      _streamTopId = topId;
                      _extraItems.clear();
                      _lastDoc = page.lastDoc;
                      _isLoadingMore = false;
                    });
                  });
                } else {
                  // Keep lastDoc cập nhật theo stream hiện tại.
                  _lastDoc = page.lastDoc ?? _lastDoc;
                }

                final fmt = DateFormat('dd/MM/yyyy HH:mm');
                final allItems = <TransactionDetails>[
                  ...page.items,
                  ..._extraItems,
                ];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: TransactionTable(
                          rows: allItems.map((tx) {
                            return TransactionRow(
                              productName: tx.productName,
                              type: tx.type,
                              quantity: tx.quantity,
                              date: fmt.format(tx.timestamp),
                              userName: tx.userDisplay,
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_lastDoc != null)
                      Center(
                        child: FilledButton(
                          onPressed: _isLoadingMore
                              ? null
                              : () => _loadMore(
                                    inventoryService: inventoryService,
                                    from: from,
                                  ),
                          child: _isLoadingMore
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Tải thêm'),
                        ),
                      ),
                    const SizedBox(height: 12),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
