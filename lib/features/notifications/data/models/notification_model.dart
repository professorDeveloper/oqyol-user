import '../../domain/entities/notification.dart';

AppNotificationType parseNotificationType(String? raw) {
  switch (raw?.toUpperCase()) {
    case 'ORDER':
      return AppNotificationType.order;
    case 'OFFER':
      return AppNotificationType.offer;
    case 'WALLET':
      return AppNotificationType.wallet;
    case 'SYSTEM':
      return AppNotificationType.system;
    case 'REFERRAL':
      return AppNotificationType.referral;
    default:
      return AppNotificationType.unknown;
  }
}

AppNotification notificationFromJson(Map<String, dynamic> j) {
  return AppNotification(
    id: (j['id'] ?? '').toString(),
    title: (j['title'] ?? '').toString(),
    body: (j['body'] ?? j['message'] ?? '').toString(),
    type: parseNotificationType(j['type']?.toString()),
    isRead: j['isRead'] == true || j['read'] == true,
    createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '') ??
        DateTime.now(),
    data: j['data'] is Map ? Map<String, dynamic>.from(j['data'] as Map) : null,
  );
}
