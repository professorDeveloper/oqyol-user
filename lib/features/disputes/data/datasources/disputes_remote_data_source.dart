import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/entities/dispute.dart';
import '../models/dispute_model.dart';

abstract class DisputesRemoteDataSource {
  Future<List<Dispute>> list({int page = 1, int limit = 30});
  Future<Dispute> open({
    required String orderId,
    required String reason,
    required String description,
  });
}

class DisputesRemoteDataSourceImpl implements DisputesRemoteDataSource {
  DisputesRemoteDataSourceImpl(this._dio);
  final Dio _dio;

  static const String _path = '/api/disputes';

  @override
  Future<List<Dispute>> list({int page = 1, int limit = 30}) async {
    final response = await _dio.get(
      _path,
      queryParameters: {'page': page, 'limit': limit},
    );
    final raw = _unwrap(response);
    final list = raw is List
        ? raw
        : raw is Map && raw['items'] is List
            ? raw['items'] as List
            : const <dynamic>[];
    return list
        .whereType<Map>()
        .map((e) => disputeFromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<Dispute> open({
    required String orderId,
    required String reason,
    required String description,
  }) async {
    final response = await _dio.post(
      _path,
      data: {
        'orderId': orderId,
        'reason': reason,
        'description': description,
      },
    );
    final raw = _unwrap(response);
    final map = raw is Map
        ? raw.cast<String, dynamic>()
        : <String, dynamic>{};
    return disputeFromJson(map);
  }

  dynamic _unwrap(Response response) {
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? body['message'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
        code: body['code']?.toString(),
      );
    }
    return body is Map && body.containsKey('data') ? body['data'] : body;
  }
}
