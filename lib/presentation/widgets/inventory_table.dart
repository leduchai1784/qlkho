import 'package:flutter/material.dart';

/// Bản ghi hàng inventory.
class InventoryRow {
  const InventoryRow({
    required this.productName,
    required this.sku,
    required this.stock,
    required this.minStock,
    this.status,
  });

  final String productName;
  final String sku;
  final int stock;
  final int minStock;
  final String? status; // 'low', 'ok', etc.
}

/// Bảng danh sách tồn kho.
class InventoryTable extends StatelessWidget {
  const InventoryTable({
    super.key,
    required this.rows,
  });

  final List<InventoryRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              theme.colorScheme.surfaceContainerHighest,
            ),
            columns: const [
              DataColumn(label: Text('Sản phẩm')),
              DataColumn(label: Text('SKU')),
              DataColumn(label: Text('Tồn kho'), numeric: true),
              DataColumn(label: Text('Tối thiểu'), numeric: true),
              DataColumn(label: Text('Trạng thái')),
            ],
            rows: rows
                .map(
                  (r) => DataRow(
                    cells: [
                      DataCell(Text(r.productName)),
                      DataCell(Text(r.sku)),
                      DataCell(Text('${r.stock}')),
                      DataCell(Text('${r.minStock}')),
                      DataCell(
                        Chip(
                          label: Text(
                            r.stock < r.minStock ? 'Thấp' : 'Bình thường',
                            style: const TextStyle(fontSize: 12),
                          ),
                          backgroundColor: r.stock < r.minStock
                              ? Colors.amber.withValues(alpha: 0.3)
                              : Colors.green.withValues(alpha: 0.2),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
