import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_routes.dart';
import '../providers/core_providers.dart';
import '../widgets/sidebar.dart';

/// Layout chính: sidebar + nội dung.
class AppLayout extends ConsumerWidget {
  const AppLayout({super.key, required this.child, this.currentPath});

  final Widget child;
  final String? currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = currentPath ?? GoRouterState.of(context).uri.path;
    final notifier = ref.watch(authRoleNotifierProvider);
    final role = notifier.role;
    final selectedIndex = AppSidebar.indexForPath(path, role);
    // Stack + Positioned: sidebar luôn vẽ phía trên vùng nội dung (tránh preview camera /
    // HtmlElementView trên web hoặc platform view đè lên cột trái khiến menu như bị mất).
    // ClipRect trên Expanded: cắt platform view trong khung nội dung.
    return Scaffold(
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(width: 280),
              const VerticalDivider(width: 1, thickness: 1),
              Expanded(
                child: ClipRect(clipBehavior: Clip.hardEdge, child: child),
              ),
            ],
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: AppSidebar(
              role: role,
              selectedIndex: selectedIndex,
              onSelected: (_) {},
              onLogout: () async {
                final authService = ref.read(authServiceProvider);
                await authService.signOut();
                if (!context.mounted) return;
                context.go(AppRoutes.login);
              },
            ),
          ),
        ],
      ),
    );
  }
}
