import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_roles.dart';
import '../../core/constants/app_routes.dart';

class SidebarItem {
  const SidebarItem({
    required this.title,
    required this.route,
    required this.icon,
    required this.roles,
  });

  final String title;
  final String route;
  final IconData icon;

  /// Roles: 'ADMIN' | 'MANAGER' | 'STAFF'
  final List<String> roles;
}

/// Sidebar navigation theo role (ADMIN/MANAGER/STAFF).
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.role,
    required this.selectedIndex,
    this.onSelected,
    this.onLogout,
  });

  final AppRole role;
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  final Future<void> Function()? onLogout;

  static const _allItems = <SidebarItem>[
    SidebarItem(
      title: 'Dashboard',
      route: AppRoutes.dashboard,
      icon: Icons.dashboard,
      roles: ['ADMIN', 'MANAGER', 'STAFF'],
    ),
    SidebarItem(
      title: 'Admin',
      route: AppRoutes.adminUsers,
      icon: Icons.admin_panel_settings_outlined,
      roles: ['ADMIN'],
    ),
    SidebarItem(
      title: 'Products',
      route: AppRoutes.products,
      icon: Icons.inventory_2,
      roles: ['ADMIN', 'MANAGER'],
    ),
    SidebarItem(
      title: 'Inventory',
      route: AppRoutes.inventory,
      icon: Icons.warehouse,
      roles: ['ADMIN', 'MANAGER', 'STAFF'],
    ),
    SidebarItem(
      title: 'QR Scanner',
      route: AppRoutes.inventoryScan,
      icon: Icons.qr_code_scanner,
      roles: ['ADMIN', 'STAFF'],
    ),
    SidebarItem(
      title: 'Transactions',
      route: AppRoutes.transactions,
      icon: Icons.history,
      roles: ['ADMIN', 'MANAGER', 'STAFF'],
    ),
    SidebarItem(
      title: 'Approvals',
      route: AppRoutes.approvals,
      icon: Icons.rule_folder_outlined,
      roles: ['ADMIN', 'MANAGER'],
    ),
    SidebarItem(
      title: 'Reports',
      route: AppRoutes.reports,
      icon: Icons.assessment,
      roles: ['ADMIN', 'MANAGER'],
    ),
    SidebarItem(
      title: 'Analytics',
      route: AppRoutes.analytics,
      icon: Icons.analytics,
      roles: ['ADMIN', 'MANAGER'],
    ),
  ];

  static String _roleToString(AppRole role) {
    return switch (role) {
      AppRole.admin => 'ADMIN',
      AppRole.manager => 'MANAGER',
      AppRole.staff => 'STAFF',
    };
  }

  List<SidebarItem> _visibleItems() {
    final currentUserRole = _roleToString(role);
    final filteredItems = _allItems
        .where((i) => i.roles.contains(currentUserRole))
        .toList();

    // Debug print theo yêu cầu.
    // ignore: avoid_print
    print('Current role: $currentUserRole');
    // ignore: avoid_print
    print('Visible menu: ${filteredItems.length}');

    return filteredItems;
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems();
    final safeSelectedIndex = selectedIndex.clamp(
      0,
      items.isNotEmpty ? items.length - 1 : 0,
    );

    return SizedBox(
      width: 280,
      child: Material(
        elevation: 6,
        shadowColor: Colors.black26,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: items.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final selected = index == safeSelectedIndex;
                  return ListTile(
                    leading: Icon(
                      item.icon,
                      color: selected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).iconTheme.color,
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    selected: selected,
                    selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
                    onTap: () {
                      onSelected?.call(index);
                      context.go(item.route);
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text(
                'Đăng xuất',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: onLogout,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  static int indexForPath(String path, AppRole role) {
    final currentUserRole = _roleToString(role);
    final items = _allItems
        .where((i) => i.roles.contains(currentUserRole))
        .toList(growable: false);

    final normalized = path.startsWith('/product-detail')
        ? AppRoutes.products
        : path;
    for (var i = 0; i < items.length; i++) {
      final p = items[i].route;
      if (normalized == p || normalized.startsWith('$p/')) return i;
    }
    return 0;
  }
}
