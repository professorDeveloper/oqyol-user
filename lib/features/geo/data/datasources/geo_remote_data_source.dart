import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/district_model.dart';
import '../models/region_model.dart';

abstract class GeoRemoteDataSource {
  Future<List<RegionModel>> getRegions();

  Future<List<DistrictModel>> getDistricts(String regionId);
}

class GeoRemoteDataSourceImpl implements GeoRemoteDataSource {
  GeoRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<RegionModel>> getRegions() async {
    final response = await _dio.get(ApiConstants.regions);
    final data = _unwrapList(response);
    return data
        .map((e) => RegionModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<List<DistrictModel>> getDistricts(String regionId) async {
    final response = await _dio.get(ApiConstants.districtsFor(regionId));
    final data = _unwrapList(response);
    return data
        .map((e) => DistrictModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  List<Map> _unwrapList(Response response) {
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
        code: body['code']?.toString(),
      );
    }
    final raw = body is Map && body.containsKey('data') ? body['data'] : body;
    if (raw is List) return raw.whereType<Map>().toList();
    return const [];
  }
}
