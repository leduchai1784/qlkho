import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_roles.dart';
import 'firebase_service.dart';
import 'firestore_service.dart';

/// Notifier kết hợp trạng thái auth + role cho GoRouter redirect.
/// Khi user đăng nhập, fetch role từ Firestore users/{uid}.
class AuthRoleNotifier extends ChangeNotifier {
  AuthRoleNotifier() {
    _subscription = FirebaseService.auth.authStateChanges().listen(_onAuthChanged);
    // Đồng bộ phiên hiện tại ngay lập tức (stream có thể chậm hơn một frame).
    final initial = FirebaseService.auth.currentUser;
    if (initial == null) {
      _user = null;
      _role = AppRole.staff;
      _roleLoaded = true;
      notifyListeners();
    } else {
      // Gọi async: set roleLoaded=false và fetch role (giống luồng đăng nhập).
      _onAuthChanged(initial);
    }
  }

  StreamSubscription<User?>? _subscription;
  User? _user;
  AppRole _role = AppRole.staff;
  bool _roleLoaded = false;

  User? get user => _user;
  AppRole get role => _role;
  bool get roleLoaded => _roleLoaded;

  Future<void> _onAuthChanged(User? u) async {
    _user = u;
    if (u == null) {
      _role = AppRole.staff;
      _roleLoaded = true;
      notifyListeners();
      return;
    }

    final uid = u.uid;
    _roleLoaded = false;
    notifyListeners();

    try {
      final doc = await const FirestoreService().users().doc(uid).get();
      if (_user?.uid != uid) return; // Đã đổi user / đăng xuất — bỏ qua kết quả cũ.
      final data = doc.data();
      _role = (data != null && data.containsKey('role'))
          ? AppRole.fromFirestore(data['role'])
          : AppRole.staff;
    } catch (_) {
      if (_user?.uid != uid) return;
      _role = AppRole.staff;
    }
    if (_user?.uid != uid) return;
    _roleLoaded = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Instance dùng chung cho router và UI.
final authRoleNotifier = AuthRoleNotifier();
