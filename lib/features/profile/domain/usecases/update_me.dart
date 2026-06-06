import 'dart:io';

import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../repositories/profile_repository.dart';

class UpdateMe {
  UpdateMe(this.repository);
  final ProfileRepository repository;

  Future<Result<AuthUser>> call(UpdateMeParams p) => repository.updateMe(
        firstName: p.firstName,
        lastName: p.lastName,
        avatar: p.avatar,
      );
}

class UpdateMeParams extends Equatable {
  final String? firstName;
  final String? lastName;
  final File? avatar;

  const UpdateMeParams({this.firstName, this.lastName, this.avatar});

  @override
  List<Object?> get props => [firstName, lastName, avatar?.path];
}
