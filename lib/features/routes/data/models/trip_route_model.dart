import '../../domain/entities/trip_route.dart';

class TripRouteModel extends TripRoute {
  const TripRouteModel({
    required super.id,
    required super.fromRegionId,
    required super.fromRegionName,
    required super.toRegionId,
    required super.toRegionName,
    super.distanceKm,
    super.estimatedMinutes,
    super.basePrice,
  });

  factory TripRouteModel.fromJson(Map<String, dynamic> json) {
    final from = (json['fromRegion'] ?? json['from']) as Map?;
    final to = (json['toRegion'] ?? json['to']) as Map?;

    return TripRouteModel(
      id: (json['id'] ?? '').toString(),
      fromRegionId: (from?['id'] ?? json['fromRegionId'] ?? '').toString(),
      fromRegionName: (from?['name'] ?? json['fromRegionName'] ?? '').toString(),
      toRegionId: (to?['id'] ?? json['toRegionId'] ?? '').toString(),
      toRegionName: (to?['name'] ?? json['toRegionName'] ?? '').toString(),
      distanceKm: _parseDouble(json['distanceKm'] ?? json['distance']),
      estimatedMinutes: _parseInt(
        json['estimatedMinutes'] ?? json['durationMinutes'] ?? json['duration'],
      ),
      basePrice: _parseInt(json['basePrice'] ?? json['price']),
    );
  }

  static double? _parseDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}
