part of 'sessions_bloc.dart';

enum SessionsStatus { initial, loading, success, failure }

class SessionsState extends Equatable {
  final SessionsStatus status;
  final List<Session> items;
  final String? errorMessage;
  final String? deletingId;

  const SessionsState({
    this.status = SessionsStatus.initial,
    this.items = const [],
    this.errorMessage,
    this.deletingId,
  });

  SessionsState copyWith({
    SessionsStatus? status,
    List<Session>? items,
    String? errorMessage,
    String? deletingId,
    bool clearDeletingId = false,
    bool clearError = false,
  }) {
    return SessionsState(
      status: status ?? this.status,
      items: items ?? this.items,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      deletingId: clearDeletingId ? null : (deletingId ?? this.deletingId),
    );
  }

  @override
  List<Object?> get props => [status, items, errorMessage, deletingId];
}
