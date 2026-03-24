import '../constants/app_roles.dart';
import '../constants/app_routes.dart';

/// Role guard helper: kiểm tra quyền truy cập route & ẩn UI theo role.
/// - STAFF: scan + inventory
/// - MANAGER: reports + analytics
/// - ADMIN: full access
class RoleGuard {
  const RoleGuard._();

  /// Kiểm tra role có được phép truy cập path không.
  static bool canAccessRoute(String path, AppRole role) {
    final p = path.startsWith('/') ? path : '/$path';
    final allowed = _allowedRoutes(role);
    for (final r in allowed) {
      if (p == r || p.startsWith('$r/')) return true;
    }
    // product-detail/:id, product-detail/:id/qr
    if (role == AppRole.admin || role == AppRole.manager) {
      if (p.startsWith('/product-detail/')) return true;
      if (p.startsWith('/products')) return true;
    }
    return false;
  }

  /// Route mặc định khi redirect theo role (trang đích sau login).
  static String defaultRouteFor(AppRole role) {
    return switch (role) {
      AppRole.staff => AppRoutes.inventoryScan,
      AppRole.manager => AppRoutes.reports,
      AppRole.admin => AppRoutes.dashboard,
    };
  }

  /// Danh sách routes mà role được phép truy cập.
  static List<String> _allowedRoutes(AppRole role) {
    return switch (role) {
      AppRole.staff => [
        AppRoutes.dashboard,
        AppRoutes.inventory,
        AppRoutes.inventoryScan,
        AppRoutes.transactions,
      ],
      AppRole.manager => [
        AppRoutes.dashboard,
        AppRoutes.products,
        AppRoutes.inventory,
        AppRoutes.transactions,
        AppRoutes.approvals,
        AppRoutes.reports,
        AppRoutes.analytics,
      ],
      AppRole.admin => [
        AppRoutes.splash,
        AppRoutes.dashboard,
        AppRoutes.home,
        AppRoutes.adminUsers,
        AppRoutes.products,
        AppRoutes.productDetail,
        AppRoutes.productQr,
        AppRoutes.inventory,
        AppRoutes.inventoryScan,
        AppRoutes.transactions,
        AppRoutes.approvals,
        AppRoutes.reports,
        AppRoutes.analytics,
      ],
    };
  }

  /// Sidebar item: (path, label, iconIndex)
  static const _allSidebarItems = [
    (path: AppRoutes.dashboard, label: 'Dashboard', icon: 0),
    (path: AppRoutes.adminUsers, label: 'Admin', icon: 8),
    (path: AppRoutes.products, label: 'Products', icon: 1),
    (path: AppRoutes.inventory, label: 'Inventory', icon: 2),
    (path: AppRoutes.inventoryScan, label: 'QR Scanner', icon: 3),
    (path: AppRoutes.transactions, label: 'Transactions', icon: 4),
    (path: AppRoutes.approvals, label: 'Approvals', icon: 5),
    (path: AppRoutes.reports, label: 'Reports', icon: 6),
    (path: AppRoutes.analytics, label: 'Analytics', icon: 7),
  ];

  /// Các mục sidebar hiển thị theo role.
  static List<({String path, String label, int icon})> visibleSidebarItemsFor(
    AppRole role,
  ) {
    return _allSidebarItems
        .where((e) => canAccessRoute(e.path, role))
        .map((e) => (path: e.path, label: e.label, icon: e.icon))
        .toList();
  }

  /// Kiểm tra có cần redirect vì không có quyền không.
  /// Trả về route redirect hoặc null nếu được phép.
  static String? redirectIfForbidden(String path, AppRole role) {
    if (path == AppRoutes.login) return null;
    if (canAccessRoute(path, role)) return null;
    return defaultRouteFor(role);
  }
}
