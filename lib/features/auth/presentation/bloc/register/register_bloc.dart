import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/complete_register.dart';

part 'register_event.dart';
part 'register_state.dart';

class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  RegisterBloc({required this.completeRegister})
    : super(const RegisterState()) {
    on<RegisterSubmitted>(_onSubmit);
  }

  final CompleteRegister completeRegister;

  Future<void> _onSubmit(
    RegisterSubmitted event,
    Emitter<RegisterState> emit,
  ) async {
    emit(state.copyWith(status: RegisterStatus.loading, errorMessage: null));
    final result = await completeRegister(
      CompleteRegisterParams(
        registerToken: event.registerToken,
        firstName: event.firstName,
        lastName: event.lastName,
        referralCode: event.referralCode,
        avatar: event.avatar,
      ),
    );
    result.when(
      success: (_) => emit(state.copyWith(status: RegisterStatus.success)),
      failure: (error) => emit(
        state.copyWith(
          status: RegisterStatus.failure,
          errorMessage: error.toString(),
        ),
      ),
    );
  }
}
