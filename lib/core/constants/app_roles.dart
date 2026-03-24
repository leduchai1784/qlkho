/// Vai trò người dùng cho RBAC.
/// - [STAFF]: Scan QR + Inventory
/// - [MANAGER]: Reports + Analytics
/// - [ADMIN]: Full access
enum AppRole {
  /// Nhân viên kho: chỉ scan + kiểm kho
  staff,
  /// Quản lý: báo cáo + thống kê
  manager,
  /// Admin: toàn quyền
  admin;

  static AppRole fromFirestore(dynamic value) {
    final v = (value ?? '').toString().trim().toLowerCase();
    switch (v) {
      case 'admin':
      case 'systemadmin':
      case 'system_admin':
      case '3':
        return AppRole.admin;
      case 'manager':
      case 'warehousemanager':
      case 'warehouse_manager':
      case '2':
        return AppRole.manager;
      case 'staff':
      case 'warehousestaff':
      case 'warehouse_staff':
      case '1':
      default:
        return AppRole.staff;
    }
  }

  String toFirestore() => switch (this) {
        AppRole.staff => 'STAFF',
        AppRole.manager => 'MANAGER',
        AppRole.admin => 'ADMIN',
      };
}

