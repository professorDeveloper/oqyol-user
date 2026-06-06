import 'package:equatable/equatable.dart';

class Session extends Equatable {
  final String id;
  final String? deviceId;
  final String? deviceName;
  final DateTime? createdAt;
  final DateTime? lastActiveAt;
  final DateTime? expiresAt;
  final bool isCurrent;

  const Session({
    required this.id,
    this.deviceId,
    this.deviceName,
    this.createdAt,
    this.lastActiveAt,
    this.expiresAt,
    this.isCurrent = false,
  });

  @override
  List<Object?> get props => [
    id,
    deviceId,
    deviceName,
    createdAt,
    lastActiveAt,
    expiresAt,
    isCurrent,
  ];
}
