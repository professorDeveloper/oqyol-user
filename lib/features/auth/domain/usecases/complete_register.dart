import 'dart:io';

import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../entities/auth_tokens.dart';
import '../repositories/auth_repository.dart';

class CompleteRegister {
  CompleteRegister(this.repository);
  final AuthRepository repository;

  Future<Result<AuthTokens>> call(CompleteRegisterParams params) {
    return repository.completeRegister(
      registerToken: params.registerToken,
      firstName: params.firstName,
      lastName: params.lastName,
      referralCode: params.referralCode,
      avatar: params.avatar,
    );
  }
}

class CompleteRegisterParams extends Equatable {
  final String registerToken;
  final String firstName;
  final String lastName;
  final String? referralCode;
  final File? avatar;

  const CompleteRegisterParams({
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
