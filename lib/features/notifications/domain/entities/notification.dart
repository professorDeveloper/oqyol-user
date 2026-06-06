import 'package:equatable/equatable.dart';

enum AppNotificationType { order, offer, wallet, system, referral, unknown }

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.data,
  });

  final String id;
  final String title;
  final String body;
  final AppNotificationType type;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic>? data;

  /// Convenience: extract orderId if present in data payload.
  String? get orderId =>
      data?['orderId']?.toString() ?? data?['order_id']?.toString();

  @override
  List<Object?> get props => [id, title, body, type, isRead, createdAt, data];
}

class NotificationsPage extends Equatable {
  const NotificationsPage({
    required this.items,
    required this.unreadTotal,
    required this.page,
    required this.totalPages,
  });

  final List<AppNotification> items;
  final int unreadTotal;
  final int page;
  final int totalPages;

  @override
  List<Object?> get props => [items, unreadTotal, page, totalPages];
}
