class AppRoutes {
  static const splash = '/';
  static const login = '/login';

  /// Chờ fetch role sau khi đã xác thực (tránh flicker route).
  static const authLoading = '/auth-loading';

  static const dashboard = '/dashboard';

  static const home = '/home';

  // Products
  static const products = '/products';
  static const productDetail = '/product-detail/:id';
  static const productQr = '/product-detail/:id/qr';

  // Kept for compatibility (chưa chắc được route hóa ở router hiện tại)
  static const productCreate = '/products/create';
  static const productEdit = '/products/edit/:id';

  // Helper để tạo URL với tham số
  static String productDetailById(String id) => '/product-detail/$id';
  static String productQrById(String id) => '/product-detail/$id/qr';
  static String productEditById(String id) => '/products/edit/$id';

  // Inventory
  static const inventory = '/inventory';
  static const inventoryScan = '/inventory-scan';

  // (Các hằng API/feature cũ, giữ để tránh vỡ code tham chiếu)
  static const qrScan = '/inventory/scan';
  static const importGoods = '/inventory/import';
  static const exportGoods = '/inventory/export';
  static const inventoryCheck = '/inventory/check';

  // Route pages
  static const transactions = '/transactions';
  static const approvals = '/approvals';

  // Analytics
  static const analytics = '/analytics';

  // Admin
  static const adminUsers = '/admin/users';

  // Reports
  static const reports = '/reports';
}
