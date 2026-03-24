import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_firestore_datasource.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl(this._ds);

  final ProductFirestoreDataSource _ds;

  @override
  Stream<List<Product>> watchAll() => _ds.watchAll();

  @override
  Future<Product?> getById(String id) => _ds.getById(id);

  @override
  Future<Product?> getByQrCode(String qrCode) => _ds.getByQrCode(qrCode);

  @override
  Future<void> create(Product product) {
    final model = ProductModel(
      id: product.id,
      name: product.name,
      category: product.category,
      sku: product.sku,
      qrCode: product.qrCode,
      price: product.price,
      stock: product.stock,
      minimumStock: product.minimumStock,
      description: product.description,
      createdAt: product.createdAt,
    );
    return _ds.create(model);
  }

  @override
  Future<void> update(Product product) {
    final model = ProductModel(
      id: product.id,
      name: product.name,
      category: product.category,
      sku: product.sku,
      qrCode: product.qrCode,
      price: product.price,
      stock: product.stock,
      minimumStock: product.minimumStock,
      description: product.description,
      createdAt: product.createdAt,
    );
    return _ds.update(model);
  }

  @override
  Future<void> delete(String productId) => _ds.delete(productId);

  @override
  Future<void> updateStock({
    required String productId,
    required int newStock,
  }) => _ds.updateStock(productId: productId, newStock: newStock);
}
