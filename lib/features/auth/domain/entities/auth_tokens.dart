import 'package:equatable/equatable.dart';

import 'auth_user.dart';

class AuthTokens extends Equatable {
  final String accessToken;
  final String refreshToken;
  final AuthUser user;

  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  @override
  List<Object?> get props => [accessToken, refreshToken, user];
}
