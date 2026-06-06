part of 'register_bloc.dart';

sealed class RegisterEvent extends Equatable {
  const RegisterEvent();
  @override
  List<Object?> get props => [];
}

class RegisterSubmitted extends RegisterEvent {
  final String registerToken;
  final String firstName;
  final String lastName;
  final String? referralCode;
  final File? avatar;

  const RegisterSubmitted({
    required this.registerToken,
    required this.firstName,
    required this.lastName,
    this.referralCode,
    this.avatar,
  });

  @override
  List<Object?> get props => [
    registerToken,
    firstName,
    lastName,
    referralCode,
    avatar?.path,
  ];
}
