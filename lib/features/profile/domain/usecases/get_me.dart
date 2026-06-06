import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../repositories/profile_repository.dart';

class GetMe {
  GetMe(this.repository);
  final ProfileRepository repository;

  Future<Result<AuthUser>> call() => repository.getMe();
}
