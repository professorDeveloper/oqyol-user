import 'dart:async';

import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../storage/token_storage.dart';

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.storage,
    required this.refreshDio,
    required this.onAuthFailure,
  });

  final TokenStorage storage;
  final Dio refreshDio;
  final FutureOr<void> Function() onAuthFailure;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra['skipAuth'] != true) {
      final token = storage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra['retried'] == true;
    final isRefreshCall = err.requestOptions.path.contains(
      ApiConstants.refresh,
    );
    final isSkipAuth = err.requestOptions.extra['skipAuth'] == true;

    if (!isUnauthorized ||
        alreadyRetried ||
        isRefreshCall ||
        isSkipAuth) {
      return handler.next(err);
    }

    final refreshToken = storage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await onAuthFailure();
      return handler.next(err);
    }

    try {
      final response = await refreshDio.post(
        ApiConstants.refresh,
        data: {'refreshToken': refreshToken},
        options: Options(extra: {'skipAuth': true}),
      );
      final body = response.data;
      final data = body is Map && body['data'] is Map
          ? (body['data'] as Map).cast<String, dynamic>()
          : (body is Map ? body.cast<String, dynamic>() : <String, dynamic>{});
      final newAccess = data['accessToken'] as String?;
      final newRefresh = data['refreshToken'] as String?;
      if (newAccess == null || newRefresh == null) {
        await onAuthFailure();
        return handler.next(err);
      }
      await storage.saveTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );

      final retryOptions = err.requestOptions
        ..headers['Authorization'] = 'Bearer $newAccess'
        ..extra['retried'] = true;

      final retryResponse = await refreshDio.fetch(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException {
      await onAuthFailure();
      return handler.next(err);
    }
  }
}
