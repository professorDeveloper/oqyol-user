import '../../../../core/result/result.dart';
import '../repositories/profile_repository.dart';

class RequestAccountDeletion {
  RequestAccountDeletion(this.repository);
  final ProfileRepository repository;

  Future<Result<void>> call() => repository.requestAccountDeletion();
}
