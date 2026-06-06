import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/verify_otp_result.dart';
import '../repositories/auth_repository.dart';

class VerifyOtp implements UseCase<VerifyOtpResult, VerifyOtpParams> {
  VerifyOtp(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<VerifyOtpResult>> call(VerifyOtpParams params) {
    return repository.verifyOtp(phone: params.phone, code: params.code);
  }
}

class VerifyOtpParams extends Equatable {
  final String phone;
  final String code;
  const VerifyOtpParams({required this.phone, required this.code});

  @override
  List<Object?> get props => [phone, code];
}
