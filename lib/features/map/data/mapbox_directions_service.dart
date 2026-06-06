import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/api_constants.dart';

class MapboxDirectionsService {
  MapboxDirectionsService(this._dio);

  final Dio _dio;

  Future<DirectionsResult> getDriving({
    required LatLng from,
    required LatLng to,
  }) async {
    final url =
        'https://api.mapbox.com/directions/v5/mapbox/driving/'
        '${from.longitude},${from.latitude};${to.longitude},${to.latitude}';

    final response = await _dio.get(
      url,
      queryParameters: {
        'geometries': 'geojson',
        'overview': 'full',
        'access_token': ApiConstants.mapboxToken,
      },
      options: Options(extra: {'skipAuth': true}),
    );

    final data = response.data;
    if (data is! Map ||
        data['routes'] is! List ||
        (data['routes'] as List).isEmpty) {
      return const DirectionsResult(points: [], distanceMeters: 0, durationSeconds: 0);
    }
    final route = (data['routes'] as List).first as Map;
    final geometry = route['geometry'] as Map?;
    final coords = geometry?['coordinates'] as List?;
    final points = (coords ?? [])
        .whereType<List>()
        .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
        .toList();
    return DirectionsResult(
      points: points,
      distanceMeters: (route['distance'] as num?)?.toDouble() ?? 0,
      durationSeconds: (route['duration'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DirectionsResult {
  const DirectionsResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
}
