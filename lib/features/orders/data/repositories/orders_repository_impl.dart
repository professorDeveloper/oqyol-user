import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/orders_repository.dart';
import '../datasources/orders_remote_data_source.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl(this.remote);

  final OrdersRemoteDataSource remote;

  Future<Result<T>> _guard<T>(Future<T> Function() task) async {
    try {
      return Success(await task());
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<CreatedOrder>> create(CreateOrderRequest req) =>
      _guard(() => remote.create(req));

  @override
  Future<Result<OrdersPage>> mine({
    List<String>? status,
    int page = 1,
    int limit = 20,
  }) =>
      _guard(() => remote.myOrders(status: status, page: page, limit: limit));

  @override
  Future<Result<TripOrder>> getById(String id) =>
      _guard<TripOrder>(() => remote.getById(id));

  @override
  Future<Result<List<DriverOffer>>> offers(String orderId) =>
      _guard<List<DriverOffer>>(() async {
        final list = await remote.getOffers(orderId);
        return list;
      });

  @override
  Future<Result<void>> acceptOffer(String offerId) =>
      _guard(() => remote.acceptOffer(offerId));

  @override
  Future<Result<void>> rejectOffer(String offerId) =>
      _guard(() => remote.rejectOffer(offerId));

  @override
  Future<Result<void>> cancel(String orderId, String reason) =>
      _guard(() => remote.cancel(orderId, reason));

  @override
  Future<Result<void>> rate(
    String orderId, {
    required int score,
    String? comment,
  }) =>
      _guard(() => remote.rate(orderId, score: score, comment: comment));

  AppFailure _mapError(Object e) {
    if (e is UnauthorizedException) return UnauthorizedFailure(e.message);
    if (e is ServerException) {
      return ServerFailure(
        e.message,
        statusCode: e.statusCode,
        code: e.code,
      );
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
          String message;
          String? code;
          if (body is Map) {
            message =
                (body['error'] ?? body['message'] ?? 'Request failed').toString();
            code = body['code']?.toString();
          } else {
            message = e.message ?? 'Request failed';
          }
          if (e.response?.statusCode == 401) {
            return UnauthorizedFailure(message);
          }
          return ServerFailure(
            message,
            statusCode: e.response?.statusCode,
            code: code,
          );
      }
    }
    return const UnknownFailure();
  }
}
