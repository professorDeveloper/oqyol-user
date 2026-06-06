import '../repositories/intro_repository.dart';

class MarkIntroSeen {
  MarkIntroSeen(this.repository);

  final IntroRepository repository;

  Future<void> call() => repository.markIntroSeen();
}
