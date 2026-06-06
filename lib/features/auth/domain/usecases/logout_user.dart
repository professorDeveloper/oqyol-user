import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class LogoutUser implements UseCase<void, NoParams> {
  LogoutUser(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<void>> call(NoParams params) {
    return repository.logout();
  }
}
