part of 'auth_bloc.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState extends Equatable {
  final AuthStatus status;

  const AuthState._(this.status);

  const AuthState.unknown() : this._(AuthStatus.unknown);
  const AuthState.authenticated() : this._(AuthStatus.authenticated);
  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated);

  @override
  List<Object?> get props => [status];
}
