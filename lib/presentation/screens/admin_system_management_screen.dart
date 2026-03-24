import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_roles.dart';
import '../../core/services/admin_service.dart';
import '../../domain/entities/app_user.dart';
import '../providers/core_providers.dart';

class AdminSystemManagementScreen extends ConsumerStatefulWidget {
  const AdminSystemManagementScreen({super.key});

  @override
  ConsumerState<AdminSystemManagementScreen> createState() =>
      _AdminSystemManagementScreenState();
}

class _AdminSystemManagementScreenState
    extends ConsumerState<AdminSystemManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Admin System Management',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Users'),
              Tab(text: 'Settings'),
              Tab(text: 'Backup'),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [_UsersTab(), _SettingsTab(), _BackupTab()],
            ),
          ),
        ],
      ),
    );
  }
}

class _UsersTab extends ConsumerWidget {
  const _UsersTab();
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(adminServiceProvider);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () => _showUserDialog(context, ref),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Thêm tài khoản'),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Chỉ ADMIN được phép tạo tài khoản.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: service.watchUsers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final users = snapshot.data ?? const <AppUser>[];
              if (users.isEmpty) {
                return const Center(child: Text('Chưa có user nào.'));
              }
              return ListView.separated(
                itemCount: users.length,
                separatorBuilder: (_, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final u = users[index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(u.email),
                      subtitle: Text(
                        'UID: ${u.uid}\nRole: ${u.role.toFirestore()} - Tạo: ${dateFmt.format(u.createdAt)}',
                      ),
                      isThreeLine: true,
                      trailing: Wrap(
                        spacing: 8,
                        children: [
                          IconButton(
                            tooltip: 'Sửa',
                            onPressed: () =>
                                _showUserDialog(context, ref, user: u),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Xóa',
                            onPressed: () async {
                              try {
                                await ref
                                    .read(adminServiceProvider)
                                    .deleteUser(u.uid);
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Xóa user thất bại: ${_friendlyError(e)}',
                                    ),
                                  ),
                                );
                                return;
                              }
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Đã xóa user.')),
                              );
                            },
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _showUserDialog(
    BuildContext context,
    WidgetRef ref, {
    AppUser? user,
  }) async {
    final emailController = TextEditingController(text: user?.email ?? '');
    final nameController = TextEditingController();
    final passwordController = TextEditingController();
    AppRole role = user?.role ?? AppRole.staff;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(user == null ? 'Thêm tài khoản' : 'Sửa tài khoản'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (!_emailRegex.hasMatch(s)) {
                      return 'Email không hợp lệ';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Tên hiển thị (tùy chọn)',
                  ),
                ),
                if (user == null) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Mật khẩu'),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.length < 6) {
                        return 'Mật khẩu tối thiểu 6 ký tự';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<AppRole>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: AppRole.values
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(r.toFirestore()),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) role = v;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () async {
                if (formKey.currentState?.validate() != true) return;
                final svc = ref.read(adminServiceProvider);
                try {
                  if (user == null) {
                    await svc.createUser(
                      email: emailController.text,
                      password: passwordController.text,
                      role: role,
                      name: nameController.text,
                    );
                  } else {
                    await svc.updateUser(
                      uid: user.uid,
                      email: emailController.text,
                      role: role,
                      name: nameController.text,
                    );
                  }
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Lưu user thất bại: ${_friendlyError(e)}'),
                    ),
                  );
                  return;
                }
                if (!context.mounted) return;
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      user == null
                          ? 'Đã tạo tài khoản.'
                          : 'Đã cập nhật tài khoản.',
                    ),
                  ),
                );
              },
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    );
  }

  static String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.contains('permission-denied')) {
      return 'Bạn không có quyền thao tác (cần tài khoản ADMIN).';
    }
    if (raw.contains('invalid-argument')) {
      return 'Dữ liệu không hợp lệ.';
    }
    return raw;
  }
}

class _SettingsTab extends ConsumerStatefulWidget {
  const _SettingsTab();

  @override
  ConsumerState<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<_SettingsTab> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(adminServiceProvider);
    return StreamBuilder<WarehouseSettings>(
      stream: service.watchWarehouseSettings(),
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data != null) {
          _nameController.text = data.name;
          _locationController.text = data.location;
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cấu hình kho',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Tên kho',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Địa điểm',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    await service.saveWarehouseSettings(
                      name: _nameController.text,
                      location: _locationController.text,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã lưu cấu hình kho.')),
                    );
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Lưu cấu hình'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BackupTab extends ConsumerWidget {
  const _BackupTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sao lưu dữ liệu',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Xuất nhanh dữ liệu users/products/transactions dưới dạng JSON.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                final json = await ref
                    .read(adminServiceProvider)
                    .exportBackupJson();
                final bytes = utf8.encode(json);
                final file = XFile.fromData(
                  bytes,
                  mimeType: 'application/json',
                  name: 'backup_warehouse.json',
                );
                await Share.shareXFiles([file], text: 'Firestore backup');
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã xuất backup JSON.')),
                );
              },
              icon: const Icon(Icons.file_download_outlined),
              label: const Text('Xuất backup'),
            ),
          ],
        ),
      ),
    );
  }
}
