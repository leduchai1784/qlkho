import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/services/inventory_service.dart';
import '../../domain/entities/transaction_status.dart';
import '../../domain/entities/transaction_type.dart';
import '../providers/core_providers.dart';

class ApproveTransactionsScreen extends ConsumerWidget {
  const ApproveTransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventoryService = ref.watch(inventoryServiceProvider);
    final auth = ref.watch(authServiceProvider);
    final approverId = auth.currentUser?.uid ?? '';
    final fmt = DateFormat('dd/MM/yyyy HH:mm');

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Duyệt giao dịch nhập/xuất',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Chờ duyệt'),
                      Tab(text: 'Đã xử lý'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TabBarView(
                      children: [
                        StreamBuilder<List<TransactionDetails>>(
                          stream: inventoryService.watchPendingTransactions(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  'Không tải được danh sách chờ duyệt.\nKiểm tra quyền MANAGER/ADMIN hoặc Firestore rules.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              );
                            }

                            final items = snapshot.data ?? const <TransactionDetails>[];
                            if (items.isEmpty) {
                              return const Center(
                                child: Text('Không có giao dịch chờ duyệt.'),
                              );
                            }
                            return _PendingList(
                              items: items,
                              approverId: approverId,
                              inventoryService: inventoryService,
                              fmt: fmt,
                            );
                          },
                        ),
                        StreamBuilder<List<TransactionDetails>>(
                          stream: inventoryService.watchReviewedTransactions(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  'Không tải được lịch sử duyệt giao dịch.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              );
                            }

                            final items = snapshot.data ?? const <TransactionDetails>[];
                            if (items.isEmpty) {
                              return const Center(
                                child: Text('Chưa có giao dịch nào được xử lý.'),
                              );
                            }
                            return _ReviewedList(items: items, fmt: fmt);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingList extends StatelessWidget {
  const _PendingList({
    required this.items,
    required this.approverId,
    required this.inventoryService,
    required this.fmt,
  });

  final List<TransactionDetails> items;
  final String approverId;
  final InventoryService inventoryService;
  final DateFormat fmt;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final tx = items[index];
        final isImport = tx.type == TransactionType.import;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.productName, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text('QR: ${tx.productQr}')),
                    Chip(label: Text(isImport ? 'Nhập: +${tx.quantity}' : 'Xuất: -${tx.quantity}')),
                    Chip(label: Text('Tạo: ${fmt.format(tx.timestamp)}')),
                    Chip(label: Text('Bởi: ${tx.userDisplay}')),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: approverId.isEmpty
                          ? null
                          : () async {
                              final result = await inventoryService.approveTransaction(
                                transactionId: tx.id,
                                approvedBy: approverId,
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result.success
                                        ? 'Đã duyệt giao dịch.'
                                        : (result.errorMessage ?? 'Duyệt thất bại.'),
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.check),
                      label: const Text('Duyệt'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: approverId.isEmpty
                          ? null
                          : () async {
                              final result = await inventoryService.rejectTransaction(
                                transactionId: tx.id,
                                approvedBy: approverId,
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result.success
                                        ? 'Đã từ chối giao dịch.'
                                        : (result.errorMessage ?? 'Từ chối thất bại.'),
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.close),
                      label: const Text('Từ chối'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReviewedList extends StatelessWidget {
  const _ReviewedList({required this.items, required this.fmt});

  final List<TransactionDetails> items;
  final DateFormat fmt;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final tx = items[index];
        final isImport = tx.type == TransactionType.import;
        final isApproved = tx.status == TransactionStatus.approved;
        final statusColor = isApproved
            ? Colors.green.shade700
            : Colors.red.shade700;
        return Card(
          child: ListTile(
            title: Text(tx.productName),
            subtitle: Text(
              '${isImport ? 'Nhập' : 'Xuất'} ${tx.quantity} • ${fmt.format(tx.timestamp)}\nBởi: ${tx.userDisplay}',
            ),
            trailing: Chip(
              label: Text(isApproved ? 'Đã duyệt' : 'Đã từ chối'),
              labelStyle: const TextStyle(color: Colors.white),
              backgroundColor: statusColor,
            ),
          ),
        );
      },
    );
  }
}
