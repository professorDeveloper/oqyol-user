import 'dart:io';

import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this.remote);

  final ProfileRemoteDataSource remote;

  @override
  Future<Result<AuthUser>> getMe() async {
    try {
      final user = await remote.getMe();
      return Success(user);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<AuthUser>> updateMe({
    String? firstName,
    String? lastName,
    File? avatar,
  }) async {
    try {
      final user = await remote.updateMe(
        firstName: firstName,
        lastName: lastName,
        avatar: avatar,
      );
      return Success(user);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<void>> requestAccountDeletion() async {
    try {
      await remote.requestAccountDeletion();
      return const Success(null);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

  @override
  Future<Result<void>> deleteAccount({
    required String otpCode,
    String? reason,
  }) async {
    try {
      await remote.deleteAccount(otpCode: otpCode, reason: reason);
      return const Success(null);
    } catch (e) {
      return Failure(_mapError(e));
    }
  }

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
