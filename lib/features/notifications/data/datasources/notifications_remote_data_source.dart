import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/entities/notification.dart';
import '../models/notification_model.dart';

abstract class NotificationsRemoteDataSource {
  Future<NotificationsPage> list({int page = 1, int limit = 20, bool? isRead});
  Future<void> markRead(String id);
  Future<void> markAllRead();
}

class NotificationsRemoteDataSourceImpl implements NotificationsRemoteDataSource {
  NotificationsRemoteDataSourceImpl(this._dio);
  final Dio _dio;

  @override
  Future<NotificationsPage> list({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) async {
    final response = await _dio.get(
      '/api/notifications',
      queryParameters: {
        'page': page,
        'limit': limit,
        'isRead': ?isRead,
      },
    );
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? body['message'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
      );
    }
    final raw = body is Map && body.containsKey('data') ? body['data'] : body;
    if (raw is Map) {
      final items = (raw['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => notificationFromJson(e.cast<String, dynamic>()))
          .toList();
      return NotificationsPage(
        items: items,
        unreadTotal: (raw['unreadTotal'] as num?)?.toInt() ??
            items.where((i) => !i.isRead).length,
        page: (raw['page'] as num?)?.toInt() ?? page,
        totalPages: (raw['totalPages'] as num?)?.toInt() ?? 1,
      );
    }
    if (raw is List) {
      final items = raw
          .whereType<Map>()
          .map((e) => notificationFromJson(e.cast<String, dynamic>()))
          .toList();
      return NotificationsPage(
        items: items,
        unreadTotal: items.where((i) => !i.isRead).length,
        page: 1,
        totalPages: 1,
      );
    }
    return const NotificationsPage(
      items: [],
      unreadTotal: 0,
      page: 1,
      totalPages: 1,
    );
  }

  @override
  Future<void> markRead(String id) async {
    await _dio.patch('/api/notifications/$id/read');
  }

  @override
  Future<void> markAllRead() async {
    await _dio.patch('/api/notifications/read-all');
  }
}
