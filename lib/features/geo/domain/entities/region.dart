import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

class Region extends Equatable {
  final String id;
  final String name;
  final String? code;
  final double? lat;
  final double? lng;

  const Region({
    required this.id,
    required this.name,
    this.code,
    this.lat,
    this.lng,
  });

  LatLng? get center =>
      (lat != null && lng != null) ? LatLng(lat!, lng!) : null;

  @override
  List<Object?> get props => [id, name, code, lat, lng];
}
