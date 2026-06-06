import 'dart:io';

import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/auth_user.dart';

abstract class ProfileRepository {
  Future<Result<AuthUser>> getMe();

  Future<Result<AuthUser>> updateMe({
    String? firstName,
    String? lastName,
    File? avatar,
  });

  Future<Result<void>> requestAccountDeletion();

  Future<Result<void>> deleteAccount({
    required String otpCode,
    String? reason,
  });
}
