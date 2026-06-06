import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

class HomeAddress extends Equatable {
  const HomeAddress({
    required this.point,
    required this.address,
    this.regionId,
    this.regionName,
  });

  final LatLng point;
  final String address;
  final String? regionId;
  final String? regionName;

  Map<String, dynamic> toJson() => {
        'lat': point.latitude,
        'lng': point.longitude,
        'address': address,
        if (regionId != null) 'regionId': regionId,
        if (regionName != null) 'regionName': regionName,
      };

  static HomeAddress? fromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    final lat = (j['lat'] as num?)?.toDouble();
    final lng = (j['lng'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return HomeAddress(
      point: LatLng(lat, lng),
      address: (j['address'] ?? '').toString(),
      regionId: j['regionId']?.toString(),
      regionName: j['regionName']?.toString(),
    );
  }

  @override
  List<Object?> get props => [point, address, regionId, regionName];
}
