import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/api_constants.dart';

class MapboxGeocodingService {
  MapboxGeocodingService(this._dio);

  final Dio _dio;

  Future<List<GeocodeResult>> search(
    String query, {
    LatLng? proximity,
    int limit = 6,
    String? language,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final encoded = Uri.encodeComponent(q);
    final url =
        'https://api.mapbox.com/geocoding/v5/mapbox.places/$encoded.json';

    final params = <String, dynamic>{
      'access_token': ApiConstants.mapboxToken,
      'country': 'uz',
      'limit': limit,
      'autocomplete': true,
      'types': 'place,locality,neighborhood,address,poi,district,region',
    };
    if (language != null) params['language'] = language;
    if (proximity != null) {
      params['proximity'] = '${proximity.longitude},${proximity.latitude}';
    }

    final response = await _dio.get(
      url,
      queryParameters: params,
      options: Options(extra: {'skipAuth': true}),
    );

    return _parseFeatures(response.data);
  }

  Future<GeocodeResult?> reverse(
    LatLng point, {
    String? language,
  }) async {
    final url =
        'https://api.mapbox.com/geocoding/v5/mapbox.places/'
        '${point.longitude},${point.latitude}.json';

    final response = await _dio.get(
      url,
      queryParameters: {
        'access_token': ApiConstants.mapboxToken,
        'language': ?language,
        'limit': 1,
        'types': 'address,place,locality,neighborhood,poi',
      },
      options: Options(extra: {'skipAuth': true}),
    );

    final results = _parseFeatures(response.data);
    return results.isEmpty ? null : results.first;
  }

  List<GeocodeResult> _parseFeatures(dynamic data) {
    if (data is! Map) return const [];
    final features = data['features'];
    if (features is! List) return const [];
    return features
        .whereType<Map>()
        .map(_featureToResult)
        .whereType<GeocodeResult>()
        .toList(growable: false);
  }

  GeocodeResult? _featureToResult(Map f) {
    final center = f['center'];
    if (center is! List || center.length < 2) return null;
    final lng = (center[0] as num).toDouble();
    final lat = (center[1] as num).toDouble();
    final name = (f['text'] as String?) ?? (f['place_name'] as String? ?? '');
    final placeName = (f['place_name'] as String?) ?? name;
    final context = (f['context'] as List?)
            ?.whereType<Map>()
            .map((c) => c['text'] as String?)
            .whereType<String>()
            .toList() ??
        const [];
    return GeocodeResult(
      title: name,
      subtitle: _buildSubtitle(placeName, name, context),
      point: LatLng(lat, lng),
    );
  }

  String _buildSubtitle(String placeName, String title, List<String> context) {
    if (placeName.isNotEmpty && placeName != title) {
      final parts = placeName.split(',').map((s) => s.trim()).toList();
      if (parts.isNotEmpty && parts.first == title) {
        parts.removeAt(0);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }
    return context.join(', ');
  }
}

class GeocodeResult {
  const GeocodeResult({
    required this.title,
    required this.subtitle,
    required this.point,
  });

  final String title;
  final String subtitle;
  final LatLng point;
}
