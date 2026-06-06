part of 'verify_bloc.dart';

enum VerifyStatus {
  initial,
  loading,
  authenticated,
  registrationRequired,
  failure,
}

class VerifyState extends Equatable {
  final VerifyStatus status;
  final String? registerToken;
  final String? errorMessage;

  const VerifyState({
    this.status = VerifyStatus.initial,
    this.registerToken,
    this.errorMessage,
  });

  VerifyState copyWith({
    VerifyStatus? status,
    String? registerToken,
    String? errorMessage,
  }) {
    return VerifyState(
      status: status ?? this.status,
      registerToken: registerToken ?? this.registerToken,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, registerToken, errorMessage];
}
