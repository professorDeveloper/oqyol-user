part of 'verify_bloc.dart';

sealed class VerifyEvent extends Equatable {
  const VerifyEvent();
  @override
  List<Object?> get props => [];
}

class VerifyCodeSubmitted extends VerifyEvent {
  final String phone;
  final String code;
  const VerifyCodeSubmitted({required this.phone, required this.code});

  @override
  List<Object?> get props => [phone, code];
}

class VerifyReset extends VerifyEvent {
  const VerifyReset();
}
