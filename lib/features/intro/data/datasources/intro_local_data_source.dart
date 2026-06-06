import 'package:hive/hive.dart';

abstract class IntroLocalDataSource {
  bool hasSeenIntro();

  Future<void> markIntroSeen();
}

class IntroLocalDataSourceImpl implements IntroLocalDataSource {
  IntroLocalDataSourceImpl(this._box);

  final Box<bool> _box;

  static const String boxName = 'oqyol_intro';
  static const String _kSeen = 'seen';

  @override
  bool hasSeenIntro() => _box.get(_kSeen, defaultValue: false) ?? false;

  @override
  Future<void> markIntroSeen() => _box.put(_kSeen, true);
}
