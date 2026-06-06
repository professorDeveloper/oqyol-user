import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/usecases/check_auth_status.dart';
import '../../../domain/usecases/logout_user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.checkAuthStatus, required this.logoutUser})
    : super(const AuthState.unknown()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoggedIn>(_onLoggedIn);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final CheckAuthStatus checkAuthStatus;
  final LogoutUser logoutUser;

  void _onCheck(AuthCheckRequested event, Emitter<AuthState> emit) {
    emit(
      checkAuthStatus()
          ? const AuthState.authenticated()
          : const AuthState.unauthenticated(),
    );
  }

  void _onLoggedIn(AuthLoggedIn event, Emitter<AuthState> emit) {
    emit(const AuthState.authenticated());
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await logoutUser(const NoParams());
    emit(const AuthState.unauthenticated());
  }

  void _onSessionExpired(AuthSessionExpired event, Emitter<AuthState> emit) {
    emit(const AuthState.unauthenticated());
  }
}
