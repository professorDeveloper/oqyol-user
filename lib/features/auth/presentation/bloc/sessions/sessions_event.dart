part of 'sessions_bloc.dart';

sealed class SessionsEvent extends Equatable {
  const SessionsEvent();
  @override
  List<Object?> get props => [];
}

class SessionsLoadRequested extends SessionsEvent {
  const SessionsLoadRequested();
}

class SessionsItemDeleted extends SessionsEvent {
  final String id;
  const SessionsItemDeleted(this.id);
  @override
  List<Object?> get props => [id];
}
