import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_routes.dart';
import '../../core/guards/role_guard.dart';
import '../../core/services/auth_role_notifier.dart';
import '../../features/auth/login_screen.dart';
import '../../features/inventory/inventory_scan_screen.dart';
import '../../features/products/product_detail_screen.dart';
import '../../features/products/product_create_screen.dart';
import '../../features/products/product_qr_screen.dart';
import '../layout/app_layout.dart';
import '../screens/analytics_screen.dart';
import '../screens/admin_system_management_screen.dart';
import '../screens/approve_transactions_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/home_dashboard_screen.dart';
import '../screens/inventory_screen.dart';
import '../screens/loading_screen.dart';
import '../screens/product_list_screen.dart';
import '../screens/reports_screen.dart';
import '../screens/transaction_history_screen.dart';

String _encodeFromPath(String path) => Uri.encodeComponent(path);

String? _decodeFromPath(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    return Uri.decodeComponent(raw);
  } catch (_) {
    return null;
  }
}

/// Router chính thức (có guard auth + role bằng FirebaseAuth & Firestore).
final appRouter = GoRouter(
  debugLogDiagnostics: true,
  initialLocation: AppRoutes.dashboard,
  refreshListenable: authRoleNotifier,
  redirect: (context, state) {
    final user = authRoleNotifier.user;
    final loggedIn = user != null;
    final path = state.uri.path;
    final goingToLogin = path == AppRoutes.login;
    final goingToAuthLoading = path == AppRoutes.authLoading;
    final roleLoaded = authRoleNotifier.roleLoaded;

    // Chưa đăng nhập: không được ở màn chờ role.
    if (!loggedIn && goingToAuthLoading) {
      return AppRoutes.login;
    }

    // Chưa đăng nhập -> login.
    if (!loggedIn && !goingToLogin) {
      return AppRoutes.login;
    }

    // Đã đăng nhập nhưng role chưa tải: chỉ cho phép /auth-loading (chặn shell & flicker).
    if (loggedIn && !roleLoaded) {
      if (goingToAuthLoading) return null;
      final from = goingToLogin ? AppRoutes.dashboard : path;
      return '${AppRoutes.authLoading}?from=${_encodeFromPath(from)}';
    }

    // Đã đăng nhập + đã có role: rời màn loading -> đích hợp lệ hoặc default.
    if (loggedIn && roleLoaded && goingToAuthLoading) {
      final from = _decodeFromPath(state.uri.queryParameters['from']);
      if (from != null &&
          from != AppRoutes.authLoading &&
          from != AppRoutes.login &&
          RoleGuard.canAccessRoute(from, authRoleNotifier.role)) {
        return from;
      }
      return RoleGuard.defaultRouteFor(authRoleNotifier.role);
    }

    // Đăng nhập rồi vào /login -> về trang mặc định theo role.
    if (loggedIn && roleLoaded && goingToLogin) {
      return RoleGuard.defaultRouteFor(authRoleNotifier.role);
    }

    // Kiểm tra quyền route theo role.
    if (loggedIn && roleLoaded) {
      final redir = RoleGuard.redirectIfForbidden(path, authRoleNotifier.role);
      if (redir != null) return redir;
    }

    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (context, state) =>
          const NoTransitionPage(child: ProviderScope(child: LoginScreen())),
    ),

    GoRoute(
      path: AppRoutes.authLoading,
      pageBuilder: (context, state) =>
          const NoTransitionPage(child: AuthLoadingScreen()),
    ),

    ShellRoute(
      builder: (context, state, child) => ProviderScope(
        child: AppLayout(currentPath: state.uri.path, child: child),
      ),
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: DashboardScreen()),
        ),
        GoRoute(
          path: AppRoutes.dashboard,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: DashboardScreen()),
        ),
        GoRoute(
          path: AppRoutes.home,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: HomeDashboardScreen()),
        ),
        GoRoute(
          path: AppRoutes.adminUsers,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: AdminSystemManagementScreen()),
        ),
        GoRoute(
          path: AppRoutes.products,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ProductListScreen()),
        ),
        GoRoute(
          path: AppRoutes.productCreate,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ProductCreateScreen()),
        ),
        GoRoute(
          path: AppRoutes.productEdit,
          pageBuilder: (context, state) {
            final id = state.pathParameters['id'];
            if (id == null || id.isEmpty) {
              return const NoTransitionPage(child: _NotFoundScreen());
            }
            return NoTransitionPage(child: ProductCreateScreen(productId: id));
          },
        ),
        GoRoute(
          path: AppRoutes.productDetail,
          pageBuilder: (context, state) {
            final id = state.pathParameters['id'];
            if (id == null || id.isEmpty) {
              return const NoTransitionPage(child: _NotFoundScreen());
            }
            return NoTransitionPage(child: ProductDetailScreen(productId: id));
          },
        ),
        GoRoute(
          path: AppRoutes.productQr,
          pageBuilder: (context, state) {
            final id = state.pathParameters['id'];
            if (id == null || id.isEmpty) {
              return const NoTransitionPage(child: _NotFoundScreen());
            }
            return NoTransitionPage(child: ProductQrScreen(productId: id));
          },
        ),
        GoRoute(
          path: AppRoutes.inventory,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: InventoryScreen()),
        ),
        GoRoute(
          path: AppRoutes.inventoryScan,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: InventoryScanScreen()),
        ),
        GoRoute(
          path: AppRoutes.transactions,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: TransactionHistoryScreen()),
        ),
        GoRoute(
          path: AppRoutes.approvals,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ApproveTransactionsScreen()),
        ),
        GoRoute(
          path: AppRoutes.reports,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ReportsScreen()),
        ),
        GoRoute(
          path: AppRoutes.analytics,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: AnalyticsScreen()),
        ),
      ],
    ),

    GoRoute(
      path: '*',
      pageBuilder: (context, state) =>
          const NoTransitionPage(child: _NotFoundScreen()),
    ),
  ],
);

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Không tìm thấy')),
      body: const Center(child: Text('404 - Route không tồn tại')),
    );
  }
}
