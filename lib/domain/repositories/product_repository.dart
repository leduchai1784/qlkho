import '../entities/product.dart';

abstract interface class ProductRepository {
  Stream<List<Product>> watchAll();
  Future<Product?> getById(String id);
  Future<Product?> getByQrCode(String qrCode);
  Future<void> create(Product product);
  Future<void> update(Product product);
  Future<void> delete(String productId);
  Future<void> updateStock({required String productId, required int newStock});
}
