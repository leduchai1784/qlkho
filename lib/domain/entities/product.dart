class Product {
  const Product({
    required this.id,
    required this.name,
    this.category = '',
    required this.sku,
    required this.qrCode,
    required this.price,
    required this.stock,
    required this.minimumStock,
    required this.description,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String category;
  final String sku;
  final String qrCode;
  final double price;
  final int stock;

  /// Ngưỡng cảnh báo tồn kho thấp.
  final int minimumStock;
  final String description;
  final DateTime createdAt;

  /// Alias theo spec mới.
  int get quantity => stock;
}
