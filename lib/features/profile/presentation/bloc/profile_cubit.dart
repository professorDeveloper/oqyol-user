import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/usecases/get_me.dart';
import '../../domain/usecases/update_me.dart';

enum ProfileStatus { initial, loading, success, failure }

class ProfileState extends Equatable {
  final ProfileStatus status;
  final AuthUser? user;
  final String? errorMessage;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.user,
    this.errorMessage,
  });

  ProfileState copyWith({
    ProfileStatus? status,
    AuthUser? user,
    String? errorMessage,
  }) {
    return ProfileState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, user, errorMessage];
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required this.getMe, required this.updateMe})
      : super(const ProfileState());

  final GetMe getMe;
  final UpdateMe updateMe;

  Future<void> load() async {
    if (state.status == ProfileStatus.loading) return;
    emit(state.copyWith(status: ProfileStatus.loading, errorMessage: null));
    final result = await getMe();
    result.when(
      success: (user) =>
          emit(state.copyWith(status: ProfileStatus.success, user: user)),
      failure: (e) => emit(
        state.copyWith(
          status: ProfileStatus.failure,
          errorMessage: e.toString(),
        ),
      ),
    );
  }

  Future<void> update(UpdateMeParams params) async {
    emit(state.copyWith(status: ProfileStatus.loading, errorMessage: null));
    final result = await updateMe(params);
    result.when(
      success: (user) =>
          emit(state.copyWith(status: ProfileStatus.success, user: user)),
      failure: (e) => emit(
        state.copyWith(
          status: ProfileStatus.failure,
          errorMessage: e.toString(),
        ),
      ),
    );
  }
}
