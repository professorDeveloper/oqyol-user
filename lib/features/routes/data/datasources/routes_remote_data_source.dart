import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/trip_route_model.dart';

abstract class RoutesRemoteDataSource {
  Future<List<TripRouteModel>> search({
    required String fromRegionId,
    required String toRegionId,
  });
}

class RoutesRemoteDataSourceImpl implements RoutesRemoteDataSource {
  RoutesRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<TripRouteModel>> search({
    required String fromRegionId,
    required String toRegionId,
  }) async {
    final response = await _dio.get(
      ApiConstants.routes,
      queryParameters: {
        'fromRegionId': fromRegionId,
        'toRegionId': toRegionId,
      },
    );
    final data = _unwrapList(response);
    return data
        .map((e) => TripRouteModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  List<Map> _unwrapList(Response response) {
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? body['message'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
        code: body['code']?.toString(),
      );
    }
    final raw = body is Map && body.containsKey('data') ? body['data'] : body;
    if (raw is List) return raw.whereType<Map>().toList();
    if (raw is Map) {
      final inner = raw['items'] ?? raw['routes'];
      if (inner is List) return inner.whereType<Map>().toList();
    }
    return const [];
  }
}
