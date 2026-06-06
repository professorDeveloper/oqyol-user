class ServerException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  const ServerException(this.message, {this.statusCode, this.code});
}

class NetworkException implements Exception {
  final String message;
  const NetworkException([this.message = 'No internet connection']);
}

class UnauthorizedException implements Exception {
  final String message;
  final String? code;
  const UnauthorizedException([this.message = 'Unauthorized', this.code]);
}

class CacheException implements Exception {
  final String message;
  const CacheException([this.message = 'Cache error']);
}
