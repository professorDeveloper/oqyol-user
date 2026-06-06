import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/send_otp.dart';

part 'phone_event.dart';
part 'phone_state.dart';

class PhoneBloc extends Bloc<PhoneEvent, PhoneState> {
  PhoneBloc({required this.sendOtp}) : super(const PhoneState()) {
    on<PhoneSubmitted>(_onSubmit);
    on<PhoneReset>((_, emit) => emit(const PhoneState()));
  }

  final SendOtp sendOtp;

  Future<void> _onSubmit(PhoneSubmitted event, Emitter<PhoneState> emit) async {
    emit(state.copyWith(status: PhoneStatus.loading, phone: event.phone));
    final result = await sendOtp(SendOtpParams(phone: event.phone));
    result.when(
      success: (_) => emit(state.copyWith(status: PhoneStatus.success)),
      failure: (error) => emit(
        state.copyWith(
          status: PhoneStatus.failure,
          errorMessage: error.toString(),
        ),
      ),
    );
  }
}
