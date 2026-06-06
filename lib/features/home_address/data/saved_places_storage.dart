import 'dart:convert';

import 'package:hive/hive.dart';

import '../domain/entities/home_address.dart';

enum SavedPlaceSlot { home, work, airport }

extension SavedPlaceSlotX on SavedPlaceSlot {
  String get key => switch (this) {
        SavedPlaceSlot.home => 'place:home',
        SavedPlaceSlot.work => 'place:work',
        SavedPlaceSlot.airport => 'place:airport',
      };
}

class SavedPlacesStorage {
  SavedPlacesStorage(this._box);

  final Box<String> _box;

  HomeAddress? read(SavedPlaceSlot slot) {
    final raw = _box.get(slot.key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return HomeAddress.fromJson(decoded.cast<String, dynamic>());
      }
    } catch (_) {/* corrupt entry — ignore */}
    return null;
  }

  Map<SavedPlaceSlot, HomeAddress> readAll() {
    final out = <SavedPlaceSlot, HomeAddress>{};
    for (final s in SavedPlaceSlot.values) {
      final v = read(s);
      if (v != null) out[s] = v;
    }
    return out;
  }

  Future<void> save(SavedPlaceSlot slot, HomeAddress addr) async {
    await _box.put(slot.key, jsonEncode(addr.toJson()));
  }

  Future<void> clear(SavedPlaceSlot slot) async {
    await _box.delete(slot.key);
  }
}
