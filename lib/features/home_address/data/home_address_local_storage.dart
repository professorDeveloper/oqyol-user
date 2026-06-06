import 'dart:convert';

import 'package:hive/hive.dart';

import '../domain/entities/home_address.dart';

class HomeAddressLocalStorage {
  HomeAddressLocalStorage(this._box);

  static const boxName = 'home_address_box';
  static const _key = 'home';

  final Box<String> _box;

  HomeAddress? read() {
    final raw = _box.get(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HomeAddress.fromJson(decoded);
      }
      if (decoded is Map) {
        return HomeAddress.fromJson(decoded.cast<String, dynamic>());
      }
    } catch (_) {/* corrupt — ignore */}
    return null;
  }

  Future<void> save(HomeAddress address) async {
    await _box.put(_key, jsonEncode(address.toJson()));
  }

  Future<void> clear() async {
    await _box.delete(_key);
  }
}
