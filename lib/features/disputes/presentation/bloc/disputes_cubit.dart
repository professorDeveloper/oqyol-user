import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/dispute.dart';
import '../../domain/repositories/disputes_repository.dart';

enum DisputesStatus { initial, loading, loaded, empty, failure }

class DisputesState extends Equatable {
  const DisputesState({
    this.status = DisputesStatus.initial,
    this.items = const [],
    this.errorMessage,
  });

  final DisputesStatus status;
  final List<Dispute> items;
  final String? errorMessage;

  DisputesState copyWith({
    DisputesStatus? status,
    List<Dispute>? items,
    String? errorMessage,
  }) =>
      DisputesState(
        status: status ?? this.status,
        items: items ?? this.items,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [status, items, errorMessage];
}

class DisputesCubit extends Cubit<DisputesState> {
  DisputesCubit({required this.repo}) : super(const DisputesState());

  final DisputesRepository repo;

  Future<void> load() async {
    emit(state.copyWith(status: DisputesStatus.loading, errorMessage: null));
    final result = await repo.myDisputes(page: 1, limit: 50);
    result.when(
      success: (items) => emit(state.copyWith(
        status: items.isEmpty ? DisputesStatus.empty : DisputesStatus.loaded,
        items: items,
      )),
      failure: (e) => emit(state.copyWith(
        status: DisputesStatus.failure,
        errorMessage: e.toString(),
      )),
    );
  }
}
