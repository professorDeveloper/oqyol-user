import '../../domain/entities/auth_tokens.dart';
import 'auth_user_model.dart';

class AuthTokensModel extends AuthTokens {
  const AuthTokensModel({
    required super.accessToken,
    required super.refreshToken,
    required super.user,
  });

  factory AuthTokensModel.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    return AuthTokensModel(
      accessToken: (json['accessToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
      user: AuthUserModel.fromJson(
        userJson is Map<String, dynamic> ? userJson : const {},
      ),
    );
  }
}
