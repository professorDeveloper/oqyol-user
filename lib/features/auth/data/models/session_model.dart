import '../../domain/entities/session.dart';

class SessionModel extends Session {
  const SessionModel({
    required super.id,
    super.deviceId,
    super.deviceName,
    super.createdAt,
    super.lastActiveAt,
    super.expiresAt,
    super.isCurrent,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: (json['id'] ?? '').toString(),
      deviceId: json['deviceId'] as String?,
      deviceName: json['deviceName'] as String?,
      createdAt: _parseDate(json['createdAt']),
      lastActiveAt: _parseDate(json['lastActiveAt']),
      expiresAt: _parseDate(json['expiresAt']),
      isCurrent: json['isCurrent'] == true,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
