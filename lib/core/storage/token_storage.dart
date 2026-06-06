import 'dart:math';

import 'package:hive/hive.dart';

class TokenStorage {
  TokenStorage(this._box);

  final Box<String> _box;

  static const String boxName = 'oqyol_auth';

  static const String _kAccess = 'access_token';
  static const String _kRefresh = 'refresh_token';
  static const String _kDeviceId = 'device_id';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _box.put(_kAccess, accessToken);
    await _box.put(_kRefresh, refreshToken);
  }

  String? readAccessToken() => _box.get(_kAccess);
  String? readRefreshToken() => _box.get(_kRefresh);

  Future<void> clearTokens() async {
    await _box.delete(_kAccess);
    await _box.delete(_kRefresh);
  }

  Future<String> getOrCreateDeviceId() async {
    final existing = _box.get(_kDeviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    final id = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _box.put(_kDeviceId, id);
    return id;
  }
}
