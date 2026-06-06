import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/entities/session.dart';
import '../../../domain/usecases/delete_session.dart';
import '../../../domain/usecases/get_sessions.dart';

part 'sessions_event.dart';
part 'sessions_state.dart';

class SessionsBloc extends Bloc<SessionsEvent, SessionsState> {
  SessionsBloc({required this.getSessions, required this.deleteSession})
    : super(const SessionsState()) {
    on<SessionsLoadRequested>(_onLoad);
    on<SessionsItemDeleted>(_onDelete);
  }

  final GetSessions getSessions;
  final DeleteSession deleteSession;

  Future<void> _onLoad(
    SessionsLoadRequested event,
    Emitter<SessionsState> emit,
  ) async {
    emit(state.copyWith(status: SessionsStatus.loading, clearError: true));
    final result = await getSessions(const NoParams());
    result.when(
      success: (items) =>
          emit(state.copyWith(status: SessionsStatus.success, items: items)),
      failure: (error) => emit(
        state.copyWith(
          status: SessionsStatus.failure,
          errorMessage: error.toString(),
        ),
      ),
    );
  }

  Future<void> _onDelete(
    SessionsItemDeleted event,
    Emitter<SessionsState> emit,
  ) async {
    emit(state.copyWith(deletingId: event.id, clearError: true));
    final result = await deleteSession(DeleteSessionParams(id: event.id));
    result.when(
      success: (_) {
        final remaining = state.items.where((s) => s.id != event.id).toList();
        emit(state.copyWith(items: remaining, clearDeletingId: true));
      },
      failure: (error) => emit(
        state.copyWith(errorMessage: error.toString(), clearDeletingId: true),
      ),
    );
  }
}
