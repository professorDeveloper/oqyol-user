import '../../../../core/result/result.dart';
import '../entities/notification.dart';

abstract class NotificationsRepository {
  Future<Result<NotificationsPage>> list({
    int page = 1,
    int limit = 20,
    bool? isRead,
  });
  Future<Result<void>> markRead(String id);
  Future<Result<void>> markAllRead();
}
