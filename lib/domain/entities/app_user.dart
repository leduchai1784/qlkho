import '../../core/constants/app_roles.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final String uid;
  final String email;
  final AppRole role;
  final DateTime createdAt;

  AppUser copyWith({
    String? uid,
    String? email,
    AppRole? role,
    DateTime? createdAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
