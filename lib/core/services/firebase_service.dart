import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Tập trung khởi tạo & truy cập Firebase (Auth/Firestore) từ một nơi.
///
/// Lưu ý production:
/// - Bạn cần cấu hình Firebase bằng `flutterfire configure` để app có
///   `google-services.json` / `GoogleService-Info.plist`.
class FirebaseService {
  FirebaseService._();

  static final auth = FirebaseAuth.instance;
  static final firestore = FirebaseFirestore.instance;

  static Future<void> initialize() async {
    await Firebase.initializeApp();
  }
}

