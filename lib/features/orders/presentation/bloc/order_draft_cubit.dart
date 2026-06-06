import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/order_draft.dart';

class OrderDraftCubit extends Cubit<OrderDraft> {
  OrderDraftCubit() : super(const OrderDraft());

  void setFromRegion({required String id, required String name}) {
    if (state.fromRegionId == id) return;
    emit(state.copyWith(
      fromRegionId: id,
      fromRegionName: name,
      fromDistrictId: null,
      fromDistrictName: null,
    ).clearedRoute());
  }

  void setFromDistrict({String? id, String? name}) {
    emit(state.copyWith(fromDistrictId: id, fromDistrictName: name));
  }

  void setToRegion({required String id, required String name}) {
    if (state.toRegionId == id) return;
    emit(state.copyWith(
      toRegionId: id,
      toRegionName: name,
    ).clearedRoute());
  }

  void setPickup(LatLng? p, String? address) {
    emit(state.copyWith(pickup: p, pickupAddress: address));
  }

  void setDropoff(LatLng? p, String? address) {
    emit(state.copyWith(dropoff: p, dropoffAddress: address));
  }

  void clearPickup() => emit(OrderDraft(
        fromRegionId: state.fromRegionId,
        fromRegionName: state.fromRegionName,
        toRegionId: state.toRegionId,
        toRegionName: state.toRegionName,
        fromDistrictId: state.fromDistrictId,
        fromDistrictName: state.fromDistrictName,
        dropoff: state.dropoff,
        dropoffAddress: state.dropoffAddress,
      ));

  void clearDropoff() => emit(OrderDraft(
        fromRegionId: state.fromRegionId,
        fromRegionName: state.fromRegionName,
        toRegionId: state.toRegionId,
        toRegionName: state.toRegionName,
        fromDistrictId: state.fromDistrictId,
        fromDistrictName: state.fromDistrictName,
        pickup: state.pickup,
        pickupAddress: state.pickupAddress,
      ));

  void selectRoute({
    required String routeId,
    required int basePrice,
    double? distanceKm,
    int? estimatedDurationMin,
  }) {
    emit(state.copyWith(
      routeId: routeId,
      basePrice: basePrice,
      distanceKm: distanceKm,
      estimatedDurationMin: estimatedDurationMin,
      passengerPrice: basePrice,
    ));
  }

  void setScheduledAt(DateTime? when) {
    emit(state.copyWith(scheduledAt: when));
  }

  void setPrice(int price) => emit(state.copyWith(passengerPrice: price));
  void setSeats(int seats) => emit(state.copyWith(seatsRequested: seats));
  void setRideType(RideType type) => emit(state.copyWith(rideType: type));

  void reset() => emit(const OrderDraft());
}
