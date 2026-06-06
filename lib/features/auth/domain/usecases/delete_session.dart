import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class DeleteSession implements UseCase<void, DeleteSessionParams> {
  DeleteSession(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<void>> call(DeleteSessionParams params) {
    return repository.deleteSession(params.id);
  }
}

class DeleteSessionParams extends Equatable {
  final String id;
  const DeleteSessionParams({required this.id});
  @override
  List<Object?> get props => [id];
}
