import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/notification.dart';
import '../../domain/repositories/notifications_repository.dart';

enum InboxStatus { initial, loading, loaded, empty, failure }

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = InboxStatus.initial,
    this.items = const [],
    this.unreadTotal = 0,
    this.errorMessage,
  });

  final InboxStatus status;
  final List<AppNotification> items;
  final int unreadTotal;
  final String? errorMessage;

  NotificationsState copyWith({
    InboxStatus? status,
    List<AppNotification>? items,
    int? unreadTotal,
    String? errorMessage,
  }) =>
      NotificationsState(
        status: status ?? this.status,
        items: items ?? this.items,
        unreadTotal: unreadTotal ?? this.unreadTotal,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [status, items, unreadTotal, errorMessage];
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({required this.repo}) : super(const NotificationsState());

  final NotificationsRepository repo;

  Timer? _poll;
  bool _disposed = false;

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(status: InboxStatus.loading, errorMessage: null));
    }
    final result = await repo.list(page: 1, limit: 30);
    if (_disposed) return;
    result.when(
      success: (page) => emit(state.copyWith(
        status:
            page.items.isEmpty ? InboxStatus.empty : InboxStatus.loaded,
        items: page.items,
        unreadTotal: page.unreadTotal,
      )),
      failure: (e) {
        if (state.items.isNotEmpty) return;
        emit(state.copyWith(
          status: InboxStatus.failure,
          errorMessage: e.toString(),
        ));
      },
    );
  }

  /// Lightweight refresh used by Inbox tab polling.
  Future<void> refreshSilently() => load(silent: true);

  void startPolling(Duration interval) {
    _poll?.cancel();
    _poll = Timer.periodic(interval, (_) => refreshSilently());
  }

  void stopPolling() {
    _poll?.cancel();
    _poll = null;
  }

  Future<void> markRead(String id) async {
    final updated = state.items
        .map((n) => n.id == id
            ? AppNotification(
                id: n.id,
                title: n.title,
                body: n.body,
                type: n.type,
                isRead: true,
                createdAt: n.createdAt,
                data: n.data,
              )
            : n)
        .toList();
    final unreadDelta =
        state.items.firstWhere((n) => n.id == id, orElse: _empty).isRead
            ? 0
            : -1;
    emit(state.copyWith(
      items: updated,
      unreadTotal: (state.unreadTotal + unreadDelta).clamp(0, 1 << 30),
    ));
    await repo.markRead(id);
  }

  Future<void> markAllRead() async {
    final updated = state.items
        .map((n) => AppNotification(
              id: n.id,
              title: n.title,
              body: n.body,
              type: n.type,
              isRead: true,
              createdAt: n.createdAt,
              data: n.data,
            ))
        .toList();
    emit(state.copyWith(items: updated, unreadTotal: 0));
    await repo.markAllRead();
  }

  static AppNotification _empty() => AppNotification(
        id: '',
        title: '',
        body: '',
        type: AppNotificationType.unknown,
        isRead: true,
        createdAt: DateTime.now(),
      );

  @override
  Future<void> close() {
    _disposed = true;
    _poll?.cancel();
    return super.close();
  }
}
