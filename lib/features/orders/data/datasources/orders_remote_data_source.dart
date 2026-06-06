import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/order_models.dart';

class CreateOrderRequest {
  const CreateOrderRequest({
    this.routeId,
    this.fromRegionId,
    this.toRegionId,
    required this.passengerPrice,
    required this.seatsRequested,
    required this.rideType,
    this.pickupLat,
    this.pickupLng,
    this.pickupAddress,
    this.dropoffLat,
    this.dropoffLng,
    this.dropoffAddress,
    this.scheduledAt,
  });

  // Route'li (admin yo'nalishi) yoki route'siz (passenger erkin narx) — kamida
  // bittasi bo'lishi kerak. routeId yo'q bo'lsa fromRegionId+toRegionId majburiy.
  final String? routeId;
  final String? fromRegionId;
  final String? toRegionId;
  final int passengerPrice;
  final int seatsRequested;
  final String rideType;
  final double? pickupLat;
  final double? pickupLng;
  final String? pickupAddress;
  final double? dropoffLat;
  final double? dropoffLng;
  final String? dropoffAddress;
  final DateTime? scheduledAt;

  Map<String, dynamic> toJson() => {
        if (routeId != null) 'routeId': routeId,
        if (fromRegionId != null) 'fromRegionId': fromRegionId,
        if (toRegionId != null) 'toRegionId': toRegionId,
        'passengerPrice': passengerPrice,
        'seatsRequested': seatsRequested,
        'rideType': rideType,
        if (pickupLat != null) 'pickupLat': pickupLat,
        if (pickupLng != null) 'pickupLng': pickupLng,
        if (pickupAddress != null && pickupAddress!.isNotEmpty)
          'pickupAddress': pickupAddress,
        if (dropoffLat != null) 'dropoffLat': dropoffLat,
        if (dropoffLng != null) 'dropoffLng': dropoffLng,
        if (dropoffAddress != null && dropoffAddress!.isNotEmpty)
          'dropoffAddress': dropoffAddress,
        if (scheduledAt != null)
          'scheduledAt': scheduledAt!.toUtc().toIso8601String(),
      };
}

class CreatedOrder {
  const CreatedOrder({required this.id, required this.status});
  final String id;
  final String status;
}

class OrdersPage {
  const OrdersPage({
    required this.items,
    required this.page,
    required this.total,
    required this.totalPages,
  });
  final List<TripOrderModel> items;
  final int page;
  final int total;
  final int totalPages;
}

abstract class OrdersRemoteDataSource {
  Future<CreatedOrder> create(CreateOrderRequest req);
  Future<OrdersPage> myOrders({
    List<String>? status,
    int page = 1,
    int limit = 20,
  });
  Future<TripOrderModel> getById(String id);
  Future<List<DriverOfferModel>> getOffers(String orderId);
  Future<void> acceptOffer(String offerId);
  Future<void> rejectOffer(String offerId);
  Future<void> cancel(String orderId, String reason);
  Future<void> rate(String orderId, {required int score, String? comment});
}

class OrdersRemoteDataSourceImpl implements OrdersRemoteDataSource {
  OrdersRemoteDataSourceImpl(this._dio);
  final Dio _dio;

  @override
  Future<CreatedOrder> create(CreateOrderRequest req) async {
    final response = await _dio.post(ApiConstants.orders, data: req.toJson());
    final data = _unwrap(response);
    return CreatedOrder(
      id: (data['id'] ?? '').toString(),
      status: (data['status'] ?? 'OPEN').toString(),
    );
  }

  @override
  Future<OrdersPage> myOrders({
    List<String>? status,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _dio.get(
      ApiConstants.myOrders,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status.join(','),
        'page': page,
        'limit': limit,
      },
    );
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? body['message'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
        code: body['code']?.toString(),
      );
    }
    final raw = body is Map && body.containsKey('data') ? body['data'] : body;
    if (raw is List) {
      return OrdersPage(
        items: raw
            .whereType<Map>()
            .map((e) => TripOrderModel.fromJson(e.cast<String, dynamic>()))
            .toList(),
        page: 1,
        total: raw.length,
        totalPages: 1,
      );
    }
    if (raw is Map) {
      final items = (raw['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => TripOrderModel.fromJson(e.cast<String, dynamic>()))
          .toList();
      return OrdersPage(
        items: items,
        page: (raw['page'] as num?)?.toInt() ?? page,
        total: (raw['total'] as num?)?.toInt() ?? items.length,
        totalPages: (raw['totalPages'] as num?)?.toInt() ?? 1,
      );
    }
    return const OrdersPage(items: [], page: 1, total: 0, totalPages: 1);
  }

  @override
  Future<TripOrderModel> getById(String id) async {
    final response = await _dio.get(ApiConstants.orderById(id));
    final data = _unwrap(response);
    return TripOrderModel.fromJson(data);
  }

  @override
  Future<List<DriverOfferModel>> getOffers(String orderId) async {
    final response = await _dio.get(ApiConstants.orderOffers(orderId));
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
      );
    }
    final raw = body is Map && body.containsKey('data') ? body['data'] : body;
    final list = raw is List
        ? raw
        : raw is Map && raw['items'] is List
            ? raw['items'] as List
            : const <dynamic>[];
    return list
        .whereType<Map>()
        .map((e) => DriverOfferModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<void> acceptOffer(String offerId) async {
    final response = await _dio.post(ApiConstants.offerAccept(offerId));
    _unwrap(response);
  }

  @override
  Future<void> rejectOffer(String offerId) async {
    final response = await _dio.post(ApiConstants.offerReject(offerId));
    _unwrap(response);
  }

  @override
  Future<void> cancel(String orderId, String reason) async {
    final response = await _dio.post(
      ApiConstants.orderCancel(orderId),
      data: {'reason': reason},
    );
    _unwrap(response);
  }

  @override
  Future<void> rate(
    String orderId, {
    required int score,
    String? comment,
  }) async {
    final response = await _dio.post(
      ApiConstants.orderRatings(orderId),
      data: {
        'score': score,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      },
    );
    _unwrap(response);
  }

  Map<String, dynamic> _unwrap(Response response) {
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? body['message'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
        code: body['code']?.toString(),
      );
    }
    final raw = body is Map && body.containsKey('data') ? body['data'] : body;
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return raw.cast<String, dynamic>();
    return <String, dynamic>{};
  }
}
