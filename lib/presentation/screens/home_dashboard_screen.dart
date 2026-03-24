import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/firebase_service.dart';
import '../../core/constants/app_routes.dart';
import '../../domain/entities/transaction_type.dart';
import '../widgets/low_stock_alert_card.dart';
import '../widgets/smart_reorder_card.dart';

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  Future<Map<String, num>> _loadDashboard() async {
    final db = FirebaseService.firestore;

    final productsSnap = await db.collection('products').get();
    final totalProducts = productsSnap.docs.length;
    final totalStock = productsSnap.docs.fold<num>(
      0,
      (acc, doc) => acc + ((doc.data()['stock'] as num?) ?? 0),
    );

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    final todaySnap = await db
        .collection('transactions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
        .get();

    int todayImports = 0;
    int todayExports = 0;
    for (final d in todaySnap.docs) {
      final data = d.data();
      final type = (data['type'] ?? '').toString().fromFirestore();
      final qty = (data['quantity'] as num?)?.toInt() ?? 0;
      if (type == TransactionType.import) {
        todayImports += qty;
      } else if (type == TransactionType.export) {
        todayExports += qty;
      }
    }

    return {
      'totalProducts': totalProducts,
      'totalStock': totalStock,
      'todayImports': todayImports,
      'todayExports': todayExports,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('QLKHO - Dashboard'),
      ),
      body: FutureBuilder<Map<String, num>>(
        future: _loadDashboard(),
        builder: (context, snapshot) {
          final data = snapshot.data;

          return RefreshIndicator(
            onRefresh: () async => _loadDashboard(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Tổng quan kho',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Sản phẩm',
                        value: data?['totalProducts']?.toString() ??
                            (snapshot.connectionState == ConnectionState.waiting
                                ? '...'
                                : '0'),
                        icon: Icons.inventory_2_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        label: 'Tồn kho',
                        value: data?['totalStock']?.toString() ??
                            (snapshot.connectionState == ConnectionState.waiting
                                ? '...'
                                : '0'),
                        icon: Icons.storage_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Nhập hôm nay',
                        value: data?['todayImports']?.toString() ??
                            (snapshot.connectionState == ConnectionState.waiting
                                ? '...'
                                : '0'),
                        icon: Icons.call_received_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        label: 'Xuất hôm nay',
                        value: data?['todayExports']?.toString() ??
                            (snapshot.connectionState == ConnectionState.waiting
                                ? '...'
                                : '0'),
                        icon: Icons.call_made_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const LowStockAlertCard(),
                const SizedBox(height: 12),
                const SmartReorderCard(),
                const SizedBox(height: 24),
                Text(
                  'Tác vụ nhanh',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _QuickActionButton(
                      icon: Icons.qr_code_scanner,
                      label: 'Quét QR tồn kho',
                      onTap: () => context.go(AppRoutes.inventoryScan),
                    ),
                    _QuickActionButton(
                      icon: Icons.inventory_2_outlined,
                      label: 'Danh sách sản phẩm',
                      onTap: () => context.go(AppRoutes.products),
                    ),
                    _QuickActionButton(
                      icon: Icons.show_chart_outlined,
                      label: 'Analytics',
                      onTap: () => context.go(AppRoutes.analytics),
                    ),
                    _QuickActionButton(
                      icon: Icons.assessment_outlined,
                      label: 'Báo cáo',
                      onTap: () => context.go(AppRoutes.reports),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 32),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
        child: Ink(
        width: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

