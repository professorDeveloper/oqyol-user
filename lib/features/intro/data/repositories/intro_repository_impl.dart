import '../../domain/repositories/intro_repository.dart';
import '../datasources/intro_local_data_source.dart';

class IntroRepositoryImpl implements IntroRepository {
  IntroRepositoryImpl(this.local);

  final IntroLocalDataSource local;

  @override
  bool hasSeenIntro() => local.hasSeenIntro();

  @override
  Future<void> markIntroSeen() => local.markIntroSeen();
}
