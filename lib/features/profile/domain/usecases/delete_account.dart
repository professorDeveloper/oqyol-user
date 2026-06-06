import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../repositories/profile_repository.dart';

class DeleteAccount {
  DeleteAccount(this.repository);
  final ProfileRepository repository;

  Future<Result<void>> call(DeleteAccountParams p) =>
      repository.deleteAccount(otpCode: p.otpCode, reason: p.reason);
}

class DeleteAccountParams extends Equatable {
  final String otpCode;
  final String? reason;

  const DeleteAccountParams({required this.otpCode, this.reason});

  @override
  List<Object?> get props => [otpCode, reason];
}
