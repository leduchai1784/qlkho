import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/analytics_service.dart';
import '../providers/core_providers.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(analyticsServiceProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: FutureBuilder<AnalyticsSnapshot>(
        future: analytics.loadAnalytics(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          }
          final data = snapshot.data;
          if (data == null) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Tổng nhập (năm)',
                        value: data.totalImport.toString(),
                        icon: Icons.arrow_downward_rounded,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        label: 'Tổng xuất (năm)',
                        value: data.totalExport.toString(),
                        icon: Icons.arrow_upward_rounded,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                Text(
                  'Nhập / Xuất theo tháng',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 220,
                  child: BarChart(
                    BarChartData(
                      barGroups: [
                        for (var m = 1; m <= 12; m++)
                          BarChartGroupData(
                            x: m,
                            barRods: [
                              BarChartRodData(
                                toY: (data.monthlySeries.imports[m] ?? 0)
                                    .toDouble(),
                                color: Colors.green,
                              ),
                              BarChartRodData(
                                toY: (data.monthlySeries.exports[m] ?? 0)
                                    .toDouble(),
                                color: Colors.red,
                              ),
                            ],
                            barsSpace: 4,
                          ),
                      ],
                      gridData: FlGridData(show: true),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final month = value.toInt();
                              if (month < 1 || month > 12) {
                                return const SizedBox();
                              }
                              return Text('$month',
                                  style: const TextStyle(fontSize: 10));
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                Text(
                  'Top sản phẩm (theo xuất)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 260,
                  child: PieChart(
                    PieChartData(
                      sections: [
                        for (final e in data.pieTopProducts)
                          PieChartSectionData(
                            value: e.value.toDouble(),
                            title:
                                (e.sku.isNotEmpty ? e.sku : e.name).substring(
                              0,
                              (e.sku.isNotEmpty ? e.sku : e.name).length > 8
                                  ? 8
                                  : (e.sku.isNotEmpty ? e.sku : e.name).length,
                            ),
                            radius: 70,
                            titleStyle:
                                const TextStyle(fontSize: 10, color: Colors.black),
                            color: _pieColorForProduct(e.productId),
                          )
                      ],
                      sectionsSpace: 2,
                      centerSpaceRadius: 35,
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                Text(
                  'Top nhập (5 sản phẩm)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ...data.topImports.map(
                  (e) => ListTile(
                    dense: true,
                    title: Text(e.name),
                    subtitle: Text('SKU: ${e.sku}'),
                    trailing: Text('${e.value}'),
                  ),
                ),

                const SizedBox(height: 16),
                Text(
                  'Top xuất (5 sản phẩm)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ...data.topExports.map(
                  (e) => ListTile(
                    dense: true,
                    title: Text(e.name),
                    subtitle: Text('SKU: ${e.sku}'),
                    trailing: Text('${e.value}'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

Color _pieColorForProduct(String id) {
  // Hash -> màu cố định để biểu đồ ổn định.
  final h = id.hashCode.abs();
  final palette = [
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.brown,
    Colors.cyan,
    Colors.redAccent,
  ];
  return palette[h % palette.length];
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

