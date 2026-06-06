import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/trip_route.dart';
import '../../domain/repositories/routes_repository.dart';
import '../datasources/routes_remote_data_source.dart';

class RoutesRepositoryImpl implements RoutesRepository {
  RoutesRepositoryImpl(this.remote);

  final RoutesRemoteDataSource remote;

  @override
  Future<Result<List<TripRoute>>> search({
    required String fromRegionId,
    required String toRegionId,
  }) async {
    try {
      final list = await remote.search(
        fromRegionId: fromRegionId,
        toRegionId: toRegionId,
      );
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
