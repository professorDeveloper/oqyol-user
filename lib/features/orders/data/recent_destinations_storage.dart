import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:latlong2/latlong.dart';

class RecentDestination {
  const RecentDestination({
    required this.point,
    required this.address,
    this.regionId,
    this.regionName,
    required this.savedAt,
  });

  final LatLng point;
  final String address;
  final String? regionId;
  final String? regionName;
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {
        'lat': point.latitude,
        'lng': point.longitude,
        'address': address,
        if (regionId != null) 'regionId': regionId,
        if (regionName != null) 'regionName': regionName,
        'savedAt': savedAt.toUtc().toIso8601String(),
      };

  static RecentDestination? fromJson(Map<String, dynamic> j) {
    final lat = (j['lat'] as num?)?.toDouble();
    final lng = (j['lng'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return RecentDestination(
      point: LatLng(lat, lng),
      address: (j['address'] ?? '').toString(),
      regionId: j['regionId']?.toString(),
      regionName: j['regionName']?.toString(),
      savedAt: DateTime.tryParse(j['savedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class RecentDestinationsStorage {
  RecentDestinationsStorage(this._box);

  static const boxName = 'recent_destinations_box';
  static const _key = 'list';
  static const _max = 5;

  final Box<String> _box;

  List<RecentDestination> read() {
    final raw = _box.get(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((m) => RecentDestination.fromJson(m.cast<String, dynamic>()))
            .whereType<RecentDestination>()
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> add(RecentDestination item) async {
    final list = read();
    // Dedupe by address (case-insensitive) + nearby coords (0.001° ~ 100m).
    list.removeWhere((e) =>
        e.address.toLowerCase() == item.address.toLowerCase() ||
        ((e.point.latitude - item.point.latitude).abs() < 0.001 &&
            (e.point.longitude - item.point.longitude).abs() < 0.001));
    list.insert(0, item);
    final trimmed = list.take(_max).toList();
    await _box.put(_key, jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }

  Future<void> clear() async => _box.delete(_key);
}
