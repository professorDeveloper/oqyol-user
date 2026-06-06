import '../../domain/entities/auth_user.dart';

class AuthUserModel extends AuthUser {
  const AuthUserModel({
    required super.id,
    required super.phone,
    required super.firstName,
    required super.lastName,
    super.avatarUrl,
    super.referralCode,
  });

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    return AuthUserModel(
      id: (json['id'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      avatarUrl: json['avatarUrl'] as String?,
      referralCode: json['referralCode'] as String?,
    );
  }
}
