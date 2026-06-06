import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/delete_account.dart';
import '../../domain/usecases/request_account_deletion.dart';

enum DeletionStep { warning, otp, done }

enum DeletionStatus { idle, loading, success, failure, locked }

class DeletionState extends Equatable {
  final DeletionStep step;
  final DeletionStatus status;
  final String? reason;
  final String? errorMessage;

  const DeletionState({
    this.step = DeletionStep.warning,
    this.status = DeletionStatus.idle,
    this.reason,
    this.errorMessage,
  });

  DeletionState copyWith({
    DeletionStep? step,
    DeletionStatus? status,
    String? reason,
    String? errorMessage,
  }) {
    return DeletionState(
      step: step ?? this.step,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [step, status, reason, errorMessage];
}

class DeletionCubit extends Cubit<DeletionState> {
  DeletionCubit({
    required this.requestDeletion,
    required this.deleteAccount,
  }) : super(const DeletionState());

  final RequestAccountDeletion requestDeletion;
  final DeleteAccount deleteAccount;

  void setReason(String? value) {
    emit(state.copyWith(reason: value?.trim()));
  }

  Future<void> requestOtp() async {
    if (state.status == DeletionStatus.loading) return;
    emit(state.copyWith(status: DeletionStatus.loading, errorMessage: null));
    final result = await requestDeletion();
    result.when(
      success: (_) => emit(
        state.copyWith(step: DeletionStep.otp, status: DeletionStatus.idle),
      ),
      failure: (e) => emit(
        state.copyWith(
          status: DeletionStatus.failure,
          errorMessage: e.toString(),
        ),
      ),
    );
  }

  Future<void> confirmWithOtp(String code) async {
    if (state.status == DeletionStatus.loading) return;
    emit(state.copyWith(status: DeletionStatus.loading, errorMessage: null));
    final result = await deleteAccount(
      DeleteAccountParams(otpCode: code, reason: state.reason),
    );
    result.when(
      success: (_) => emit(
        state.copyWith(step: DeletionStep.done, status: DeletionStatus.success),
      ),
      failure: (e) {
        final message = e.toString();
        final locked = message.toUpperCase().contains('DELETE_OTP_LOCKED');
        emit(
          state.copyWith(
            status:
                locked ? DeletionStatus.locked : DeletionStatus.failure,
            errorMessage: message,
          ),
        );
      },
    );
  }
}
