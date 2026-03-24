import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import '../../core/constants/app_routes.dart';
import '../../domain/entities/product.dart';
import '../providers/core_providers.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'Tất cả';
  bool _isImporting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filter(List<Product> all) {
    final q = _query.trim().toLowerCase();
    var output = all;
    if (_selectedCategory != 'Tất cả') {
      output = output
          .where((p) => p.category.trim() == _selectedCategory)
          .toList(growable: false);
    }
    if (q.isEmpty) return output;
    return output
        .where((p) {
          return p.name.toLowerCase().contains(q) ||
              p.sku.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q) ||
              p.qrCode.toLowerCase().contains(q);
        })
        .toList(growable: false);
  }

  String _cellToString(dynamic cell) {
    if (cell == null) return '';
    try {
      final raw = cell.value ?? cell;
      return (raw ?? '').toString().trim();
    } catch (_) {
      try {
        return cell.toString().trim();
      } catch (_) {
        return '';
      }
    }
  }

  String _normalizeHeader(String input) {
    const map = <String, String>{
      'à': 'a',
      'á': 'a',
      'ạ': 'a',
      'ả': 'a',
      'ã': 'a',
      'â': 'a',
      'ầ': 'a',
      'ấ': 'a',
      'ậ': 'a',
      'ẩ': 'a',
      'ẫ': 'a',
      'ă': 'a',
      'ằ': 'a',
      'ắ': 'a',
      'ặ': 'a',
      'ẳ': 'a',
      'ẵ': 'a',
      'è': 'e',
      'é': 'e',
      'ẹ': 'e',
      'ẻ': 'e',
      'ẽ': 'e',
      'ê': 'e',
      'ề': 'e',
      'ế': 'e',
      'ệ': 'e',
      'ể': 'e',
      'ễ': 'e',
      'ì': 'i',
      'í': 'i',
      'ị': 'i',
      'ỉ': 'i',
      'ĩ': 'i',
      'ò': 'o',
      'ó': 'o',
      'ọ': 'o',
      'ỏ': 'o',
      'õ': 'o',
      'ô': 'o',
      'ồ': 'o',
      'ố': 'o',
      'ộ': 'o',
      'ổ': 'o',
      'ỗ': 'o',
      'ơ': 'o',
      'ờ': 'o',
      'ớ': 'o',
      'ợ': 'o',
      'ở': 'o',
      'ỡ': 'o',
      'ù': 'u',
      'ú': 'u',
      'ụ': 'u',
      'ủ': 'u',
      'ũ': 'u',
      'ư': 'u',
      'ừ': 'u',
      'ứ': 'u',
      'ự': 'u',
      'ử': 'u',
      'ữ': 'u',
      'ỳ': 'y',
      'ý': 'y',
      'ỵ': 'y',
      'ỷ': 'y',
      'ỹ': 'y',
      'đ': 'd',
    };
    final lower = input.trim().toLowerCase();
    final noAccent = lower.split('').map((c) => map[c] ?? c).join();
    return noAccent.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  int _parseInt(dynamic value, {int fallback = 0}) {
    final s = _cellToString(value);
    if (s.isEmpty) return fallback;
    final normalized = s
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .replaceAll(RegExp(r'\.0+$'), '');
    final asInt = int.tryParse(normalized);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(normalized);
    if (asDouble != null) return asDouble.round();
    return fallback;
  }

  Future<void> _importFromExcel() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['xlsx', 'xls'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final bytes = picked.files.first.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw StateError('Không đọc được dữ liệu file Excel.');
      }

      final decoder = SpreadsheetDecoder.decodeBytes(bytes, update: false);
      if (decoder.tables.isEmpty) {
        throw StateError('File Excel không có sheet nào.');
      }
      final firstSheetName = decoder.tables.keys.first;
      final sheet = decoder.tables[firstSheetName];
      if (sheet == null || sheet.rows.isEmpty) {
        throw StateError('Sheet đầu tiên không có dữ liệu.');
      }

      final headers = <String, int>{};
      final headerRow = sheet.rows.first;
      for (var i = 0; i < headerRow.length; i++) {
        final h = _normalizeHeader(_cellToString(headerRow[i]));
        if (h.isNotEmpty) headers[h] = i;
      }

      int? idxOf(List<String> keys) {
        for (final k in keys) {
          if (headers.containsKey(k)) return headers[k];
        }
        // Fallback: match theo kiểu contains để nhận các header như
        // "danhmuc(category)" hoặc "soluong(quantity)".
        for (final entry in headers.entries) {
          for (final k in keys) {
            if (entry.key.contains(k) || k.contains(entry.key)) {
              return entry.value;
            }
          }
        }
        return null;
      }

      final idxName = idxOf([
        'name',
        'productname',
        'ten',
        'tensanpham',
      ]);
      final idxCategory = idxOf([
        'category',
        'categoryname',
        'danhmuc',
        'danhmucsanpham',
        'danhmuccategory',
        'nhomhang',
        'loaisanpham',
      ]);
      final idxQty = idxOf([
        'quantity',
        'stock',
        'soluong',
        'soluongquantity',
        'soluongton',
        'soluongtonkho',
        'tonkho',
      ]);
      final idxSku = idxOf(['sku', 'masku', 'masanpham']);
      final idxPrice = idxOf(['price', 'gia']);
      final idxDesc = idxOf(['description', 'mota', 'ghichu']);
      final idxMin = idxOf([
        'minimumstock',
        'minimum_stock',
        'min_stock',
        'tontoithieu',
      ]);

      if (idxName == null) {
        throw StateError(
          'Thiếu cột tên sản phẩm. Hãy đặt header như: name hoặc Tên sản phẩm.',
        );
      }

      final repo = ref.read(productRepositoryProvider);
      var createdCount = 0;
      var skippedCount = 0;
      for (var r = 1; r < sheet.rows.length; r++) {
        try {
          final row = sheet.rows[r];
          final name = idxName < row.length ? _cellToString(row[idxName]) : '';
          if (name.isEmpty) {
            skippedCount++;
            continue;
          }

          final category = (idxCategory != null && idxCategory < row.length)
              ? _cellToString(row[idxCategory])
              : '';
          final qty = (idxQty != null && idxQty < row.length)
              ? _parseInt(row[idxQty], fallback: 0)
              : 0;
          final sku = (idxSku != null && idxSku < row.length)
              ? _cellToString(row[idxSku])
              : '';
          final priceRaw = (idxPrice != null && idxPrice < row.length)
              ? _cellToString(row[idxPrice])
              : '';
          final price = double.tryParse(priceRaw) ?? 0;
          final desc = (idxDesc != null && idxDesc < row.length)
              ? _cellToString(row[idxDesc])
              : '';
          final minStock = (idxMin != null && idxMin < row.length)
              ? _parseInt(row[idxMin], fallback: 0)
              : 0;

          await repo.create(
            Product(
              id: '',
              name: name,
              category: category,
              sku: sku,
              qrCode: '',
              price: price,
              stock: qty,
              minimumStock: minStock,
              description: desc,
              createdAt: DateTime.now(),
            ),
          );
          createdCount++;
        } catch (_) {
          skippedCount++;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            skippedCount > 0
                ? 'Import xong: $createdCount thành công, $skippedCount dòng bị bỏ qua.'
                : 'Đã import $createdCount sản phẩm từ Excel.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Import thất bại: $e')));
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(productRepositoryProvider);
    return StreamBuilder<List<Product>>(
      stream: repo.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final products = snapshot.data ?? const <Product>[];
        final categorySet = <String>{
          for (final p in products)
            if (p.category.trim().isNotEmpty) p.category.trim(),
        };
        final categories = <String>['Tất cả', ...categorySet.toList()..sort()];
        if (!categories.contains(_selectedCategory)) {
          _selectedCategory = 'Tất cả';
        }
        final filtered = _filter(products);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Danh sách sản phẩm',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isImporting ? null : _importFromExcel,
                        icon: _isImporting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.upload_file),
                        label: Text(
                          _isImporting ? 'Đang import...' : 'Import từ Excel',
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => context.go(AppRoutes.productCreate),
                        icon: const Icon(Icons.add),
                        label: const Text('Thêm sản phẩm'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: 'Tìm theo tên, category, sku, qr_code',
                        border: const OutlineInputBorder(),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.clear),
                              ),
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Danh mục',
                        border: OutlineInputBorder(),
                      ),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(growable: false),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _selectedCategory = v);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (products.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'Chưa có sản phẩm. Bấm "Thêm sản phẩm" để tạo mới.',
                      ),
                    ),
                  ),
                )
              else if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('Không tìm thấy sản phẩm phù hợp.'),
                    ),
                  ),
                )
              else
                Card(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Tên')),
                        DataColumn(label: Text('Category')),
                        DataColumn(label: Text('Quantity')),
                        DataColumn(label: Text('QR')),
                        DataColumn(label: Text('Thao tác')),
                      ],
                      rows: filtered
                          .map((p) {
                            return DataRow(
                              cells: [
                                DataCell(Text(p.name)),
                                DataCell(Text(p.category)),
                                DataCell(Text('${p.quantity}')),
                                DataCell(Text(p.qrCode)),
                                DataCell(
                                  Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Chi tiết',
                                        onPressed: () => context.go(
                                          AppRoutes.productDetailById(p.id),
                                        ),
                                        icon: const Icon(
                                          Icons.visibility_outlined,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Sửa',
                                        onPressed: () => context.go(
                                          AppRoutes.productEditById(p.id),
                                        ),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'Xóa',
                                        onPressed: () async {
                                          await repo.delete(p.id);
                                        },
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          })
                          .toList(growable: false),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
