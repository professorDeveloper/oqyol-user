import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/dispute.dart';
import '../../domain/repositories/disputes_repository.dart';
import '../datasources/disputes_remote_data_source.dart';

class DisputesRepositoryImpl implements DisputesRepository {
  DisputesRepositoryImpl(this.remote);
  final DisputesRemoteDataSource remote;

  Future<Result<T>> _guard<T>(Future<T> Function() task) async {
    try {
      return Success(await task());
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<List<Dispute>>> myDisputes({int page = 1, int limit = 30}) =>
      _guard(() => remote.list(page: page, limit: limit));

  @override
  Future<Result<Dispute>> open({
    required String orderId,
    required String reason,
    required String description,
  }) =>
      _guard(() => remote.open(
            orderId: orderId,
            reason: reason,
            description: description,
          ));

  AppFailure _mapError(Object e) {
    if (e is UnauthorizedException) return UnauthorizedFailure(e.message);
    if (e is ServerException) {
      return ServerFailure(e.message, statusCode: e.statusCode, code: e.code);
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
