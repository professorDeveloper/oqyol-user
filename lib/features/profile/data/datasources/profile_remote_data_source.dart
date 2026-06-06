import 'dart:io';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../auth/data/models/auth_user_model.dart';

abstract class ProfileRemoteDataSource {
  Future<AuthUserModel> getMe();

  Future<AuthUserModel> updateMe({
    String? firstName,
    String? lastName,
    File? avatar,
  });

  Future<void> requestAccountDeletion();

  Future<void> deleteAccount({required String otpCode, String? reason});
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  ProfileRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<AuthUserModel> getMe() async {
    final response = await _dio.get(ApiConstants.me);
    return AuthUserModel.fromJson(_unwrap(response));
  }

  @override
  Future<AuthUserModel> updateMe({
    String? firstName,
    String? lastName,
    File? avatar,
  }) async {
    // Avatar mavjud bo'lsa, avval uni multipart bilan POST /api/me/avatar
    // ga yuboramiz — backend buni alohida endpoint orqali qabul qiladi.
    AuthUserModel? latest;
    if (avatar != null) {
      final form = FormData.fromMap({
        'avatar': await MultipartFile.fromFile(
          avatar.path,
          filename: avatar.path.split(Platform.pathSeparator).last,
          contentType: _imageMediaType(avatar.path),
        ),
      });
      final avatarRes = await _dio.post(
        '${ApiConstants.me}/avatar',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      latest = AuthUserModel.fromJson(_unwrap(avatarRes));
    }

    // Text maydonlar mavjud bo'lsa — JSON bilan PATCH /api/me.
    final hasTextFields = firstName != null || lastName != null;
    if (hasTextFields) {
      final body = <String, dynamic>{
        'firstName': ?firstName,
        'lastName': ?lastName,
      };
      final response = await _dio.patch(ApiConstants.me, data: body);
      latest = AuthUserModel.fromJson(_unwrap(response));
    }

    // Faqat avatar yangilangan yoki faqat text — yangi user'ni qaytaramiz.
    // Agar hech narsa o'zgartirilmagan bo'lsa, GET /api/me ni chaqiramiz.
    if (latest != null) return latest;
    final fresh = await _dio.get(ApiConstants.me);
    return AuthUserModel.fromJson(_unwrap(fresh));
  }

  @override
  Future<void> requestAccountDeletion() async {
    final response = await _dio.post(ApiConstants.meDeletionRequest);
    _unwrap(response);
  }

  @override
  Future<void> deleteAccount({
    required String otpCode,
    String? reason,
  }) async {
    final response = await _dio.delete(
      ApiConstants.me,
      data: {
        'otpCode': otpCode,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    _unwrap(response);
  }

  MediaType _imageMediaType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    return MediaType('image', 'jpeg');
  }

  Map<String, dynamic> _unwrap(Response response) {
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        (body['error'] ?? 'Request failed').toString(),
        statusCode: response.statusCode,
        code: body['code']?.toString(),
      );
    }
    final data = body is Map && body.containsKey('data') ? body['data'] : body;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return data.cast<String, dynamic>();
    return <String, dynamic>{};
  }
}
