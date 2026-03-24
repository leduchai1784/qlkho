import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../constants/app_roles.dart';
import 'firebase_service.dart';
import 'firestore_service.dart';

/// Thời gian chờ đăng nhập (tránh treo UI).
const _signInTimeout = Duration(seconds: 10);

class AuthService {
  const AuthService(this._firestore);

  final FirestoreService _firestore;

  FirebaseAuth get _auth => FirebaseService.auth;

  // Dev-only hardcoded account để đăng nhập nhanh khi test.
  static const String seededEmail = 'dev@qlkho.local';
  static const String seededPassword = '123456';

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Đăng nhập email/password với timeout 10s.
  Future<UserCredential> signInWithEmailPassword({
    required String email,
    required String password,
    Duration timeout = _signInTimeout,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    // Nếu dùng account cứng: tự tạo account khi chưa tồn tại để luôn đăng nhập được.
    if (normalizedEmail == seededEmail && password == seededPassword) {
      try {
        final cred = await _auth
            .signInWithEmailAndPassword(
              email: normalizedEmail,
              password: password,
            )
            .timeout(timeout);
        // Đảm bảo tài khoản dev cứng luôn có quyền admin trên Firestore.
        await setUserRole(cred.user!.uid, AppRole.admin);
        return cred;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
          final cred = await _auth
              .createUserWithEmailAndPassword(
                email: normalizedEmail,
                password: password,
              )
              .timeout(timeout);
          await setUserRole(cred.user!.uid, AppRole.admin);
          return cred;
        }
        rethrow;
      }
    }

    return _auth
        .signInWithEmailAndPassword(email: normalizedEmail, password: password)
        .timeout(timeout);
  }

  /// Map mã lỗi Firebase Auth sang thông báo thân thiện cho người dùng.
  static String messageFromAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Không tìm thấy tài khoản với email này.';
      case 'wrong-password':
        return 'Mật khẩu không đúng.';
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không đúng.';
      case 'invalid-email':
        return 'Địa chỉ email không hợp lệ.';
      case 'user-disabled':
        return 'Tài khoản đã bị vô hiệu hóa. Liên hệ quản trị viên.';
      case 'too-many-requests':
        return 'Quá nhiều lần thử. Vui lòng đợi một lúc rồi thử lại.';
      case 'network-request-failed':
        return 'Lỗi kết nối mạng. Kiểm tra internet và thử lại.';
      case 'operation-not-allowed':
        return 'Phương thức đăng nhập chưa được kích hoạt.';
      case 'requires-recent-login':
        return 'Vui lòng đăng nhập lại để thực hiện thao tác này.';
      default:
        return e.message ?? 'Đăng nhập thất bại. Vui lòng thử lại.';
    }
  }

  Future<UserCredential> registerWithEmailPassword({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() => _auth.signOut();

  /// Lấy role từ Firestore users/{uid}. Mặc định [AppRole.staff] nếu chưa có.
  Future<AppRole> getUserRole(String uid) async {
    final doc = await _firestore.users().doc(uid).get();
    final data = doc.data();
    if (data == null || !data.containsKey('role')) {
      return AppRole.staff;
    }
    return AppRole.fromFirestore(data['role']);
  }

  /// Ghi role vào Firestore (dùng khi tạo user mới hoặc cập nhật quyền).
  Future<void> setUserRole(String uid, AppRole role) async {
    final roleId = role.name;
    await _firestore.users().doc(uid).set({
      'uid': uid,
      'role': role.toFirestore(),
      'role_id': roleId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
