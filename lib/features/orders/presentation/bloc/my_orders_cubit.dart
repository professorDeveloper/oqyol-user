import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/order.dart';
import '../../domain/repositories/orders_repository.dart';

enum OrdersListStatus { initial, loading, loaded, empty, failure }

class MyOrdersState extends Equatable {
  const MyOrdersState({
    this.status = OrdersListStatus.initial,
    this.orders = const [],
    this.statusFilter = const [],
    this.errorMessage,
    this.refreshing = false,
  });

  final OrdersListStatus status;
  final List<TripOrder> orders;
  final List<String> statusFilter;
  final String? errorMessage;
  // Background refresh (polling, tab switch with cached data) — UI saqlaydi
  // mavjud ro'yxatni, faqat nozik indikator ko'rsatadi.
  final bool refreshing;

  MyOrdersState copyWith({
    OrdersListStatus? status,
    List<TripOrder>? orders,
    List<String>? statusFilter,
    String? errorMessage,
    bool? refreshing,
  }) =>
      MyOrdersState(
        status: status ?? this.status,
        orders: orders ?? this.orders,
        statusFilter: statusFilter ?? this.statusFilter,
        errorMessage: errorMessage,
        refreshing: refreshing ?? this.refreshing,
      );

  @override
  List<Object?> get props =>
      [status, orders, statusFilter, errorMessage, refreshing];
}

class MyOrdersCubit extends Cubit<MyOrdersState> {
  MyOrdersCubit({required this.repo}) : super(const MyOrdersState());

  final OrdersRepository repo;

  Future<void> load({List<String>? statusFilter}) async {
    final filter = statusFilter ?? state.statusFilter;
    final filterChanged = !_listEq(filter, state.statusFilter);
    // Cached data bor va filter o'zgarmagan bo'lsa — refreshing rejimi:
    // ro'yxatni saqlaymiz, tepada subtle progress bar ko'rsatamiz.
    if (state.status == OrdersListStatus.loaded && !filterChanged) {
      emit(state.copyWith(refreshing: true, errorMessage: null));
    } else {
      emit(state.copyWith(
        status: OrdersListStatus.loading,
        statusFilter: filter,
        errorMessage: null,
        refreshing: false,
      ));
    }
    final result = await repo.mine(status: filter, page: 1, limit: 30);
    result.when(
      success: (page) => emit(state.copyWith(
        status: page.items.isEmpty
            ? OrdersListStatus.empty
            : OrdersListStatus.loaded,
        orders: page.items,
        statusFilter: filter,
        refreshing: false,
      )),
      failure: (e) => emit(state.copyWith(
        // Cached data bor bo'lsa, xatoni snackbar uchun saqlaymiz, lekin
        // ro'yxat ekranda qoladi (failure ko'rsatmaymiz).
        status: state.orders.isEmpty
            ? OrdersListStatus.failure
            : OrdersListStatus.loaded,
        errorMessage: e.toString(),
        refreshing: false,
      )),
    );
  }

  bool _listEq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
