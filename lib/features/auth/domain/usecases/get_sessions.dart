import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/session.dart';
import '../repositories/auth_repository.dart';

class GetSessions implements UseCase<List<Session>, NoParams> {
  GetSessions(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<List<Session>>> call(NoParams params) {
    return repository.getSessions();
  }
}
