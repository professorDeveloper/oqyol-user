part of 'phone_bloc.dart';

enum PhoneStatus { initial, loading, success, failure }

class PhoneState extends Equatable {
  final PhoneStatus status;
  final String? phone;
  final String? errorMessage;

  const PhoneState({
    this.status = PhoneStatus.initial,
    this.phone,
    this.errorMessage,
  });

  PhoneState copyWith({
    PhoneStatus? status,
    String? phone,
    String? errorMessage,
  }) {
    return PhoneState(
      status: status ?? this.status,
      phone: phone ?? this.phone,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, phone, errorMessage];
}
