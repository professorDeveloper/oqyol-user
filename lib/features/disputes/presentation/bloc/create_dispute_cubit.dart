import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/repositories/orders_repository.dart';
import '../../domain/entities/dispute.dart';
import '../../domain/repositories/disputes_repository.dart';

enum CreateDisputeStatus { initial, loadingOrders, ready, submitting, success, failure }

class CreateDisputeState extends Equatable {
  const CreateDisputeState({
    this.status = CreateDisputeStatus.initial,
    this.orders = const [],
    this.created,
    this.errorMessage,
  });

  final CreateDisputeStatus status;
  final List<TripOrder> orders;
  final Dispute? created;
  final String? errorMessage;

  CreateDisputeState copyWith({
    CreateDisputeStatus? status,
    List<TripOrder>? orders,
    Dispute? created,
    String? errorMessage,
  }) =>
      CreateDisputeState(
        status: status ?? this.status,
        orders: orders ?? this.orders,
        created: created ?? this.created,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [status, orders, created, errorMessage];
}

class CreateDisputeCubit extends Cubit<CreateDisputeState> {
  CreateDisputeCubit({required this.disputes, required this.orders})
      : super(const CreateDisputeState());

  final DisputesRepository disputes;
  final OrdersRepository orders;

  // Backend only allows disputes on these order states.
  static const _eligible = {
    OrderStatus.accepted,
    OrderStatus.arrived,
    OrderStatus.found,
    OrderStatus.cancelled,
  };

  Future<void> loadEligibleOrders() async {
    emit(state.copyWith(
      status: CreateDisputeStatus.loadingOrders,
      errorMessage: null,
    ));
    final result = await orders.mine(page: 1, limit: 50);
    result.when(
      success: (page) {
        final eligible =
            page.items.where((o) => _eligible.contains(o.status)).toList();
        emit(state.copyWith(
          status: CreateDisputeStatus.ready,
          orders: eligible,
        ));
      },
      failure: (e) => emit(state.copyWith(
        status: CreateDisputeStatus.failure,
        errorMessage: e.toString(),
      )),
    );
  }

  Future<void> submit({
    required String orderId,
    required String reason,
    required String description,
  }) async {
    emit(state.copyWith(
      status: CreateDisputeStatus.submitting,
      errorMessage: null,
    ));
    final result = await disputes.open(
      orderId: orderId,
      reason: reason,
      description: description,
    );
    result.when(
      success: (d) => emit(state.copyWith(
        status: CreateDisputeStatus.success,
        created: d,
      )),
      failure: (e) => emit(state.copyWith(
        status: CreateDisputeStatus.failure,
        errorMessage: e.toString(),
      )),
    );
  }
}
