import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_remote_data_source.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this.remote);
  final NotificationsRemoteDataSource remote;

  Future<Result<T>> _guard<T>(Future<T> Function() task) async {
    try {
      return Success(await task());
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<NotificationsPage>> list({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) =>
      _guard(() => remote.list(page: page, limit: limit, isRead: isRead));

  @override
  Future<Result<void>> markRead(String id) => _guard(() => remote.markRead(id));

  @override
  Future<Result<void>> markAllRead() => _guard(() => remote.markAllRead());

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
