import '../repositories/auth_repository.dart';

class CheckAuthStatus {
  CheckAuthStatus(this.repository);
  final AuthRepository repository;

  bool call() => repository.isAuthenticated();
}
