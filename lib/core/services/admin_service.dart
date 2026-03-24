import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/app_roles.dart';
import '../../core/constants/firestore_paths.dart';
import '../../domain/entities/app_user.dart';
import '../../firebase_options.dart';
import 'firebase_service.dart';

class WarehouseSettings {
  const WarehouseSettings({required this.name, required this.location});

  final String name;
  final String location;
}

class AdminService {
  AdminService([FirebaseFirestore? firestore])
    : _db = firestore ?? FirebaseService.firestore;

  final FirebaseFirestore _db;
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestorePaths.users);
  CollectionReference<Map<String, dynamic>> get _roles =>
      _db.collection(FirestorePaths.roles);

  DocumentReference<Map<String, dynamic>> get _warehouseSettingDoc =>
      _db.collection(FirestorePaths.settings).doc('warehouse');

  Stream<List<AppUser>> watchUsers() {
    return _users.orderBy('createdAt', descending: true).snapshots().map((
      snap,
    ) {
      return snap.docs.map(_mapUser).toList(growable: false);
    });
  }

  Future<AppUser> createUser({
    required String email,
    required String password,
    required AppRole role,
    String? name,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_emailRegex.hasMatch(normalizedEmail)) {
      throw ArgumentError('Email không hợp lệ.');
    }
    if (password.length < 6) {
      throw ArgumentError('Mật khẩu tối thiểu 6 ký tự.');
    }

    final authCredential = await _createAuthUserOnSecondaryApp(
      email: normalizedEmail,
      password: password,
    );
    final uid = authCredential.user?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Không thể tạo user trên Firebase Authentication.');
    }

    final createdAt = DateTime.now();
    await _users.doc(uid).set({
      'uid': uid,
      'user_id': uid,
      'email': normalizedEmail,
      'name': (name ?? '').trim(),
      'role': role.toFirestore(),
      'role_id': role.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'created_at': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _tryUpsertRoleCatalog(role);
    return AppUser(
      uid: uid,
      email: normalizedEmail,
      role: role,
      createdAt: createdAt,
    );
  }

  Future<void> updateUser({
    required String uid,
    required String email,
    required AppRole role,
    String? name,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_emailRegex.hasMatch(normalizedEmail)) {
      throw ArgumentError('Email không hợp lệ.');
    }
    await _users.doc(uid).set({
      'uid': uid,
      'user_id': uid,
      'email': normalizedEmail,
      'name': (name ?? '').trim(),
      'role': role.toFirestore(),
      'role_id': role.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _tryUpsertRoleCatalog(role);
  }

  Future<void> deleteUser(String uid) async {
    await _users.doc(uid).delete();
  }

  Future<void> assignRole({required String uid, required AppRole role}) async {
    await _users.doc(uid).set({
      'role': role.toFirestore(),
      'role_id': role.name,
    }, SetOptions(merge: true));
    await _tryUpsertRoleCatalog(role);
  }

  Future<void> ensureCurrentAuthUserSynced({
    required User user,
    required AppRole defaultRole,
  }) async {
    final ref = _users.doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    await ref.set({
      'uid': user.uid,
      'email': (user.email ?? '').trim().toLowerCase(),
      'role': defaultRole.toFirestore(),
      'role_id': defaultRole.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _tryUpsertRoleCatalog(defaultRole);
  }

  Stream<WarehouseSettings> watchWarehouseSettings() {
    return _warehouseSettingDoc.snapshots().map((snap) {
      final data = snap.data() ?? const <String, dynamic>{};
      return WarehouseSettings(
        name: (data['name'] ?? 'Warehouse').toString(),
        location: (data['location'] ?? 'N/A').toString(),
      );
    });
  }

  Future<void> saveWarehouseSettings({
    required String name,
    required String location,
  }) async {
    await _warehouseSettingDoc.set({
      'name': name.trim(),
      'location': location.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> exportBackupJson() async {
    final users = await _users.get();
    final products = await _db.collection(FirestorePaths.products).get();
    final transactions = await _db
        .collection(FirestorePaths.transactions)
        .get();
    final payload = <String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),
      'users': users.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      'products': products.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      'transactions': transactions.docs
          .map((d) => {'id': d.id, ...d.data()})
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  AppUser _mapUser(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final createdAt =
        (data['createdAt'] as Timestamp?)?.toDate() ??
        DateTime.fromMillisecondsSinceEpoch(0);
    return AppUser(
      uid: (data['uid'] ?? doc.id).toString(),
      email: (data['email'] ?? '').toString(),
      role: AppRole.fromFirestore(data['role']),
      createdAt: createdAt,
    );
  }

  Future<void> _upsertRoleCatalog(AppRole role) async {
    await _roles.doc(role.name).set({
      'role_id': role.name,
      'role_name': role.toFirestore(),
      'description': switch (role) {
        AppRole.admin => 'Toàn quyền hệ thống',
        AppRole.manager => 'Quản lý vận hành và báo cáo',
        AppRole.staff => 'Nhân viên kho vận',
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _tryUpsertRoleCatalog(AppRole role) async {
    try {
      await _upsertRoleCatalog(role);
    } on FirebaseException catch (_) {
      // Không chặn luồng chính (ghi users) nếu roles catalog tạm thời chưa đủ quyền.
    }
  }

  Future<UserCredential> _createAuthUserOnSecondaryApp({
    required String email,
    required String password,
  }) async {
    final appName =
        'admin-create-user-${DateTime.now().microsecondsSinceEpoch}';
    final secondaryApp = await Firebase.initializeApp(
      name: appName,
      options: DefaultFirebaseOptions.currentPlatform,
    );
    try {
      final auth = FirebaseAuth.instanceFor(app: secondaryApp);
      return await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } finally {
      await secondaryApp.delete();
    }
  }
}
