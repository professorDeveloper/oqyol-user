import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/district.dart';
import '../../domain/entities/region.dart';
import '../../domain/repositories/geo_repository.dart';
import '../datasources/geo_remote_data_source.dart';

class GeoRepositoryImpl implements GeoRepository {
  GeoRepositoryImpl(this.remote);

  final GeoRemoteDataSource remote;

  @override
  Future<Result<List<Region>>> getRegions() async {
    try {
      final list = await remote.getRegions();
      return Success(list);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<List<District>>> getDistricts(String regionId) async {
    try {
      final list = await remote.getDistricts(regionId);
      return Success(list);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  AppFailure _mapError(Object e) {
    if (e is UnauthorizedException) return UnauthorizedFailure(e.message);
    if (e is ServerException) {
      return ServerFailure(e.message, statusCode: e.statusCode);
    }
    if (e is DioException) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.connectionError:
          return const NetworkFailure();
        default:
          final body = e.response?.data;
          final message = body is Map
              ? (body['error'] ?? body['message'] ?? 'Request failed')
                  .toString()
              : (e.message ?? 'Request failed');
          if (e.response?.statusCode == 401) {
            return UnauthorizedFailure(message);
          }
          return ServerFailure(message, statusCode: e.response?.statusCode);
      }
    }
    return const UnknownFailure();
  }
}
