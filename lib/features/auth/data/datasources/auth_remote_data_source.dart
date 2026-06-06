import 'dart:io';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/auth_tokens_model.dart';
import '../models/session_model.dart';

class VerifyOtpResponse {
  final bool isNewUser;
  final AuthTokensModel? tokens;
  final String? registerToken;

  const VerifyOtpResponse({
    required this.isNewUser,
    this.tokens,
    this.registerToken,
  });
}

abstract class AuthRemoteDataSource {
  Future<void> sendOtp(String phone);

  Future<VerifyOtpResponse> verifyOtp({
    required String phone,
    required String code,
    required String deviceId,
    required String deviceName,
  });

  Future<AuthTokensModel> completeRegister({
    required String registerToken,
    required String firstName,
    required String lastName,
    String? referralCode,
    File? avatar,
  });

  Future<void> logout();

  Future<List<SessionModel>> getSessions();

  Future<void> deleteSession(String id);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<void> sendOtp(String phone) async {
    final response = await _dio.post(
      ApiConstants.sendOtp,
      data: {'phone': phone},
      options: Options(extra: {'skipAuth': true}),
    );
    _unwrap(response);
  }

  @override
  Future<VerifyOtpResponse> verifyOtp({
    required String phone,
    required String code,
    required String deviceId,
    required String deviceName,
  }) async {
    final response = await _dio.post(
      ApiConstants.verifyOtp,
      data: {
        'phone': phone,
        'code': code,
        'deviceId': deviceId,
        'deviceName': deviceName,
        'appType': ApiConstants.appType,
      },
      options: Options(extra: {'skipAuth': true}),
    );
    final data = _unwrap(response);
    final isNew = data['isNewUser'] == true;
    if (isNew) {
      return VerifyOtpResponse(
        isNewUser: true,
        registerToken: (data['registerToken'] ?? '').toString(),
      );
    }
    return VerifyOtpResponse(
      isNewUser: false,
      tokens: AuthTokensModel.fromJson(data),
    );
  }

  @override
  Future<AuthTokensModel> completeRegister({
    required String registerToken,
    required String firstName,
    required String lastName,
    String? referralCode,
    File? avatar,
  }) async {
    final form = FormData.fromMap({
      'registerToken': registerToken,
      'firstName': firstName,
      'lastName': lastName,
      if (referralCode != null && referralCode.isNotEmpty)
        'referralCode': referralCode,
      if (avatar != null)
        'avatar': await MultipartFile.fromFile(
          avatar.path,
          filename: avatar.path.split(Platform.pathSeparator).last,
          contentType: _imageMediaType(avatar.path),
        ),
    });

    final response = await _dio.post(
      ApiConstants.completeRegister,
      data: form,
      options: Options(
        extra: {'skipAuth': true},
        contentType: 'multipart/form-data',
      ),
    );
    final data = _unwrap(response);
    return AuthTokensModel.fromJson(data);
  }

  MediaType _imageMediaType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    return MediaType('image', 'jpeg');
  }

  @override
  Future<void> logout() async {
    final response = await _dio.post(ApiConstants.logout);
    _unwrap(response);
  }

  @override
  Future<List<SessionModel>> getSessions() async {
    final response = await _dio.get(ApiConstants.sessions);
    final data = _unwrapDynamic(response);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => SessionModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<void> deleteSession(String id) async {
    final response = await _dio.delete('${ApiConstants.sessions}/$id');
    _unwrap(response);
  }

  Map<String, dynamic> _unwrap(Response response) {
    final raw = _unwrapDynamic(response);
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return raw.cast<String, dynamic>();
    return <String, dynamic>{};
  }

  dynamic _unwrapDynamic(Response response) {
    final status = response.statusCode ?? 0;
    final body = response.data;

    if (body is Map && body['success'] == false) {
      final message = (body['error'] ?? body['message'] ?? 'Request failed')
          .toString();
      final code = body['code']?.toString();
      if (status == 401) throw UnauthorizedException(message, code);
      throw ServerException(message, statusCode: status, code: code);
    }

    if (status < 200 || status >= 300) {
      if (status == 401) throw const UnauthorizedException();
      throw ServerException('Request failed', statusCode: status);
    }

    if (body is Map && body.containsKey('data')) return body['data'];
    return body;
  }
}
