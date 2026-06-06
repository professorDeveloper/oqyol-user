import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../data/datasources/orders_remote_data_source.dart';
import '../../domain/entities/order_draft.dart';
import '../../domain/usecases/create_order.dart';

enum CreateOrderStatus { idle, submitting, success, failure }

class CreateOrderState extends Equatable {
  const CreateOrderState({
    this.status = CreateOrderStatus.idle,
    this.createdOrderId,
    this.errorMessage,
    this.errorCode,
  });

  final CreateOrderStatus status;
  final String? createdOrderId;
  final String? errorMessage;
  final String? errorCode;

  CreateOrderState copyWith({
    CreateOrderStatus? status,
    String? createdOrderId,
    String? errorMessage,
    String? errorCode,
  }) =>
      CreateOrderState(
        status: status ?? this.status,
        createdOrderId: createdOrderId ?? this.createdOrderId,
        errorMessage: errorMessage,
        errorCode: errorCode,
      );

  @override
  List<Object?> get props => [status, createdOrderId, errorMessage, errorCode];
}

class CreateOrderCubit extends Cubit<CreateOrderState> {
  CreateOrderCubit({required this.createOrder}) : super(const CreateOrderState());

  final CreateOrder createOrder;

  Future<void> submit(OrderDraft draft) async {
    if (state.status == CreateOrderStatus.submitting) return;
    if (!draft.canCreateOrder) {
      emit(state.copyWith(
        status: CreateOrderStatus.failure,
        errorMessage: 'Missing order fields',
      ));
      return;
    }
    emit(state.copyWith(
      status: CreateOrderStatus.submitting,
      errorMessage: null,
    ));
    final req = CreateOrderRequest(
      routeId: draft.routeId,
      fromRegionId: draft.fromRegionId,
      toRegionId: draft.toRegionId,
      passengerPrice: draft.passengerPrice!,
      seatsRequested: draft.seatsRequested,
      rideType: draft.rideType == RideType.shared ? 'CARPOOL' : 'SOLO',
      pickupLat: draft.pickup?.latitude,
      pickupLng: draft.pickup?.longitude,
      pickupAddress: draft.pickupAddress,
      dropoffLat: draft.dropoff?.latitude,
      dropoffLng: draft.dropoff?.longitude,
      dropoffAddress: draft.dropoffAddress,
      scheduledAt: draft.scheduledAt,
    );
    final result = await createOrder(req);
    result.when(
      success: (order) => emit(state.copyWith(
        status: CreateOrderStatus.success,
        createdOrderId: order.id,
      )),
      failure: (e) => emit(state.copyWith(
        status: CreateOrderStatus.failure,
        errorMessage: e.toString(),
        errorCode: e is ServerFailure ? e.code : null,
      )),
    );
  }

  void reset() => emit(const CreateOrderState());
}
