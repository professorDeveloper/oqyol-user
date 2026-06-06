import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/entities/session.dart';
import '../../domain/entities/verify_otp_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this.remote,
    required this.storage,
    required this.getDeviceName,
  });

  final AuthRemoteDataSource remote;
  final TokenStorage storage;
  final Future<String> Function() getDeviceName;

  @override
  Future<Result<void>> sendOtp({required String phone}) async {
    try {
      await remote.sendOtp(phone);
      return const Success(null);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<VerifyOtpResult>> verifyOtp({
    required String phone,
    required String code,
  }) async {
    try {
      final deviceId = await storage.getOrCreateDeviceId();
      final deviceName = await getDeviceName();
      final response = await remote
          .verifyOtp(
            phone: phone,
            code: code,
            deviceId: deviceId,
            deviceName: deviceName,
          )
          .timeout(const Duration(seconds: 15));
      if (response.isNewUser) {
        return Success(VerifyOtpRegistrationRequired(response.registerToken!));
      }
      final tokens = response.tokens!;
      await storage.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      return Success(VerifyOtpAuthenticated(tokens));
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<AuthTokens>> completeRegister({
    required String registerToken,
    required String firstName,
    required String lastName,
    String? referralCode,
    File? avatar,
  }) async {
    try {
      final tokens = await remote.completeRegister(
        registerToken: registerToken,
        firstName: firstName,
        lastName: lastName,
        referralCode: referralCode,
        avatar: avatar,
      );
      await storage.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      return Success(tokens);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await remote.logout();
    } catch (_) {}
    await storage.clearTokens();
    return const Success(null);
  }

  @override
  Future<Result<List<Session>>> getSessions() async {
    try {
      final list = await remote.getSessions();
      return Success(list);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<void>> deleteSession(String id) async {
    try {
      await remote.deleteSession(id);
      return const Success(null);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  bool isAuthenticated() {
    final access = storage.readAccessToken();
    return access != null && access.isNotEmpty;
  }

  AppFailure _mapError(Object e) {
    if (e is UnauthorizedException) return UnauthorizedFailure(e.message);
    if (e is ServerException) {
      return ServerFailure(e.message, statusCode: e.statusCode);
    }
    if (e is TimeoutException) return const NetworkFailure();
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
