import '../../domain/entities/district.dart';

class DistrictModel extends District {
  const DistrictModel({
    required super.id,
    required super.name,
    required super.regionId,
  });

  factory DistrictModel.fromJson(Map<String, dynamic> json) {
    return DistrictModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      regionId: (json['regionId'] ?? json['region_id'] ?? '').toString(),
    );
  }
}
