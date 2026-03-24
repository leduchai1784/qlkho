import 'package:flutter/material.dart';
import '../../domain/entities/transaction_type.dart';

/// Bản ghi giao dịch.
class TransactionRow {
  const TransactionRow({
    required this.productName,
    required this.type,
    required this.quantity,
    required this.date,
    this.userName,
  });

  final String productName;
  final TransactionType type;
  final int quantity;
  final String date;
  final String? userName;
}

/// Bảng lịch sử giao dịch.
class TransactionTable extends StatelessWidget {
  const TransactionTable({
    super.key,
    required this.rows,
  });

  final List<TransactionRow> rows;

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
              DataColumn(label: Text('Loại')),
              DataColumn(label: Text('Số lượng'), numeric: true),
              DataColumn(label: Text('Ngày')),
              DataColumn(label: Text('Người thực hiện')),
            ],
            rows: rows
                .map(
                  (r) => DataRow(
                    cells: [
                      DataCell(Text(r.productName)),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: r.type == TransactionType.import
                                ? Colors.green.withValues(alpha: 0.2)
                                : Colors.orange.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            r.type.toFirestore(),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: r.type == TransactionType.import
                                  ? Colors.green.shade700
                                  : Colors.orange.shade700,
                            ),
                          ),
                        ),
                      ),
                      DataCell(Text('${r.quantity}')),
                      DataCell(Text(r.date)),
                      DataCell(Text(r.userName ?? '-')),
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
