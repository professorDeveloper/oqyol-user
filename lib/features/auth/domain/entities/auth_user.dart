import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  final String id;
  final String phone;
  final String firstName;
  final String lastName;
  final String? avatarUrl;
  final String? referralCode;

  const AuthUser({
    required this.id,
    required this.phone,
    required this.firstName,
    required this.lastName,
    this.avatarUrl,
    this.referralCode,
  });

  @override
  List<Object?> get props => [
    id,
    phone,
    firstName,
    lastName,
    avatarUrl,
    referralCode,
  ];
}
