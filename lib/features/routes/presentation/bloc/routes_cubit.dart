import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/trip_route.dart';
import '../../domain/usecases/search_routes.dart';

enum RoutesStatus { initial, loading, loaded, empty, failure }

class RoutesState extends Equatable {
  const RoutesState({
    this.status = RoutesStatus.initial,
    this.routes = const [],
    this.errorMessage,
  });

  final RoutesStatus status;
  final List<TripRoute> routes;
  final String? errorMessage;

  RoutesState copyWith({
    RoutesStatus? status,
    List<TripRoute>? routes,
    String? errorMessage,
  }) =>
      RoutesState(
        status: status ?? this.status,
        routes: routes ?? this.routes,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [status, routes, errorMessage];
}

class RoutesCubit extends Cubit<RoutesState> {
  RoutesCubit({required this.searchRoutes}) : super(const RoutesState());

  final SearchRoutes searchRoutes;

  Future<void> load({
    required String fromRegionId,
    required String toRegionId,
  }) async {
    emit(state.copyWith(status: RoutesStatus.loading, errorMessage: null));
    final result = await searchRoutes(
      fromRegionId: fromRegionId,
      toRegionId: toRegionId,
    );
    result.when(
      success: (list) => emit(state.copyWith(
        status: list.isEmpty ? RoutesStatus.empty : RoutesStatus.loaded,
        routes: list,
      )),
      failure: (e) => emit(state.copyWith(
        status: RoutesStatus.failure,
        errorMessage: e.toString(),
      )),
    );
  }
}
