import '../repositories/intro_repository.dart';

class HasSeenIntro {
  HasSeenIntro(this.repository);

  final IntroRepository repository;

  bool call() => repository.hasSeenIntro();
}
