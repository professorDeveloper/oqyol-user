import 'package:equatable/equatable.dart';

abstract class AppFailure extends Equatable implements Exception {
  final String message;
  const AppFailure(this.message);

  @override
  List<Object?> get props => [message];

  @override
  String toString() => message;
}

class ServerFailure extends AppFailure {
  final int? statusCode;
  final String? code;
  const ServerFailure(super.message, {this.statusCode, this.code});

  @override
  List<Object?> get props => [message, statusCode, code];
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([super.message = 'No internet connection']);
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure([super.message = 'Session expired']);
}

class CacheFailure extends AppFailure {
  const CacheFailure([super.message = 'Local storage error']);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([super.message = 'Something went wrong']);
}
