import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/services/report_service.dart';
import '../providers/core_providers.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late DateTimeRange _range;
  ReportType _reportType = ReportType.inventoryBalance;
  ReportFormat _format = ReportFormat.csv;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 30));
    _range = DateTimeRange(start: from, end: now);
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: _range,
    );
    if (picked == null) return;
    setState(() => _range = picked);
  }

  Future<void> _export() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      await ref.read(reportServiceProvider).exportReport(
            reportType: _reportType,
            format: _format,
            from: _range.start,
            to: _range.end,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xuất báo cáo thành công.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi xuất báo cáo: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        '${DateFormat('dd/MM/yyyy').format(_range.start)} - ${DateFormat('dd/MM/yyyy').format(_range.end)}';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Báo cáo',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 24),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Khoảng thời gian',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          dateLabel,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _pickRange,
                        icon: const Icon(Icons.date_range_outlined),
                        label: const Text('Chọn'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Loại báo cáo',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ReportType>(
                    value: _reportType,
                    items: const [
                      DropdownMenuItem(
                        value: ReportType.inventoryBalance,
                        child: Text('Tổng hợp nhập/xuất theo giai đoạn'),
                      ),
                      DropdownMenuItem(
                        value: ReportType.currentInventory,
                        child: Text('Tồn kho hiện tại'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _reportType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Định dạng',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ReportFormat>(
                    value: _format,
                    items: const [
                      DropdownMenuItem(
                        value: ReportFormat.csv,
                        child: Text('Xuất CSV'),
                      ),
                      DropdownMenuItem(
                        value: ReportFormat.pdf,
                        child: Text('Xuất PDF'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _format = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isExporting ? null : _export,
                      icon: const Icon(Icons.download),
                      label: Text(
                        _format == ReportFormat.csv
                            ? _isExporting
                                ? 'Đang tạo CSV...'
                                : 'Xuất CSV'
                            : _isExporting
                                ? 'Đang tạo PDF...'
                                : 'Xuất PDF',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            'CSV: productName, totalImport, totalExport, remainingStock. '
            'PDF: bảng + tóm tắt.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
