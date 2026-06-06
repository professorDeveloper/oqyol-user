import 'dart:io';

import '../../../../core/result/result.dart';
import '../entities/auth_tokens.dart';
import '../entities/session.dart';
import '../entities/verify_otp_result.dart';

abstract class AuthRepository {
  Future<Result<void>> sendOtp({required String phone});

  Future<Result<VerifyOtpResult>> verifyOtp({
    required String phone,
    required String code,
  });

  Future<Result<AuthTokens>> completeRegister({
    required String registerToken,
    required String firstName,
    required String lastName,
    String? referralCode,
    File? avatar,
  });

  Future<Result<void>> logout();

  Future<Result<List<Session>>> getSessions();

  Future<Result<void>> deleteSession(String id);

  bool isAuthenticated();
}
