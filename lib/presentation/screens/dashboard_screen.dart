import 'package:flutter/material.dart';

import '../widgets/stat_card.dart';

/// Mock data.
const _mockTotalProducts = 42;
const _mockTotalStock = 1250;
const _mockLowStockCount = 5;
const _mockTransactionsToday = 18;

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dashboard',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 900 ? 4 : 2;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.4,
                children: [
                  StatCard(
                    label: 'Tổng sản phẩm',
                    value: '$_mockTotalProducts',
                    icon: Icons.inventory_2_outlined,
                  ),
                  StatCard(
                    label: 'Tổng tồn kho',
                    value: '$_mockTotalStock',
                    icon: Icons.warehouse_outlined,
                  ),
                  StatCard(
                    label: 'Cảnh báo tồn thấp',
                    value: '$_mockLowStockCount',
                    icon: Icons.warning_amber_rounded,
                    color: Colors.amber,
                  ),
                  StatCard(
                    label: 'Giao dịch hôm nay',
                    value: '$_mockTransactionsToday',
                    icon: Icons.receipt_long_outlined,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
