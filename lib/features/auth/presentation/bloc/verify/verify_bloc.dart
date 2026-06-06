import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/verify_otp_result.dart';
import '../../../domain/usecases/verify_otp.dart';

part 'verify_event.dart';
part 'verify_state.dart';

class VerifyBloc extends Bloc<VerifyEvent, VerifyState> {
  VerifyBloc({required this.verifyOtp}) : super(const VerifyState()) {
    on<VerifyCodeSubmitted>(_onSubmit);
    on<VerifyReset>((_, emit) => emit(const VerifyState()));
  }

  final VerifyOtp verifyOtp;

  Future<void> _onSubmit(
    VerifyCodeSubmitted event,
    Emitter<VerifyState> emit,
  ) async {
    if (state.status == VerifyStatus.loading) return;
    emit(state.copyWith(status: VerifyStatus.loading, errorMessage: null));
    final result = await verifyOtp(
      VerifyOtpParams(phone: event.phone, code: event.code),
    );
    result.when(
      success: (value) {
        switch (value) {
          case VerifyOtpAuthenticated():
            emit(state.copyWith(status: VerifyStatus.authenticated));
          case VerifyOtpRegistrationRequired(:final registerToken):
            emit(
              state.copyWith(
                status: VerifyStatus.registrationRequired,
                registerToken: registerToken,
              ),
            );
        }
      },
      failure: (error) => emit(
        state.copyWith(
          status: VerifyStatus.failure,
          errorMessage: error.toString(),
        ),
      ),
    );
  }
}
