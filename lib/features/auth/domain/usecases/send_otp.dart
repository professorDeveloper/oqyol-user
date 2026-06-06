import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class SendOtp implements UseCase<void, SendOtpParams> {
  SendOtp(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<void>> call(SendOtpParams params) {
    return repository.sendOtp(phone: params.phone);
  }
}

class SendOtpParams extends Equatable {
  final String phone;
  const SendOtpParams({required this.phone});

  @override
  List<Object?> get props => [phone];
}
