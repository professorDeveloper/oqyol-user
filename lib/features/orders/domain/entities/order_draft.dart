import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

enum RideType { solo, shared }

class OrderDraft extends Equatable {

  const OrderDraft(
      {
    this.fromRegionId,
    this.fromRegionName,
    this.toRegionId,
    this.toRegionName,
    this.fromDistrictId,
    this.fromDistrictName,
    this.toDistrictId,
    this.toDistrictName,
    this.pickup,
    this.pickupAddress,
    this.dropoff,
    this.dropoffAddress,
    this.routeId,
    this.basePrice,
    this.distanceKm,
    this.estimatedDurationMin,
    this.passengerPrice,
    this.seatsRequested = 1,
    this.rideType = RideType.solo,
    this.scheduledAt,
  });

  final String? fromRegionId;
  final String? fromRegionName;
  final String? toRegionId;
  final String? toRegionName;
  final String? fromDistrictId;
  final String? fromDistrictName;
  final String? toDistrictId;
  final String? toDistrictName;

  final LatLng? pickup;
  final String? pickupAddress;
  final LatLng? dropoff;
  final String? dropoffAddress;

  final String? routeId;
  final int? basePrice;
  final double? distanceKm;
  final int? estimatedDurationMin;
  final int? passengerPrice;
  final int seatsRequested;
  final RideType rideType;
  final DateTime? scheduledAt;

  bool get canSearchRoutes => fromRegionId != null && toRegionId != null;
  // Order yaratish uchun: route bo'lsa routeId, route'siz holatda from/to viloyatlar
  // + narx + seat soni yetadi.
  bool get canCreateOrder =>
      passengerPrice != null &&
      seatsRequested > 0 &&
      (routeId != null || (fromRegionId != null && toRegionId != null));

  OrderDraft copyWith({
    String? fromRegionId,
    String? fromRegionName,
    String? toRegionId,
    String? toRegionName,
    String? fromDistrictId,
    String? fromDistrictName,
    String? toDistrictId,
    String? toDistrictName,
    LatLng? pickup,
    String? pickupAddress,
    LatLng? dropoff,
    String? dropoffAddress,
    String? routeId,
    int? basePrice,
    double? distanceKm,
    int? estimatedDurationMin,
    int? passengerPrice,
    int? seatsRequested,
    RideType? rideType,
    DateTime? scheduledAt,
  }) {
    return OrderDraft(
      fromRegionId: fromRegionId ?? this.fromRegionId,
      fromRegionName: fromRegionName ?? this.fromRegionName,
      toRegionId: toRegionId ?? this.toRegionId,
      toRegionName: toRegionName ?? this.toRegionName,
      fromDistrictId: fromDistrictId ?? this.fromDistrictId,
      fromDistrictName: fromDistrictName ?? this.fromDistrictName,
      toDistrictId: toDistrictId ?? this.toDistrictId,
      toDistrictName: toDistrictName ?? this.toDistrictName,
      pickup: pickup ?? this.pickup,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      dropoff: dropoff ?? this.dropoff,
      dropoffAddress: dropoffAddress ?? this.dropoffAddress,
      routeId: routeId ?? this.routeId,
      basePrice: basePrice ?? this.basePrice,
      distanceKm: distanceKm ?? this.distanceKm,
      estimatedDurationMin: estimatedDurationMin ?? this.estimatedDurationMin,
      passengerPrice: passengerPrice ?? this.passengerPrice,
      seatsRequested: seatsRequested ?? this.seatsRequested,
      rideType: rideType ?? this.rideType,
      scheduledAt: scheduledAt ?? this.scheduledAt,
    );
  }

  OrderDraft clearedRoute() => copyWith(
    routeId: null,
    basePrice: null,
    passengerPrice: null,
  );

  @override
  List<Object?> get props => [
    fromRegionId,
    fromRegionName,
    toRegionId,
    toRegionName,
    fromDistrictId,
    fromDistrictName,
    toDistrictId,
    toDistrictName,
    pickup,
    pickupAddress,
    dropoff,
    dropoffAddress,
    routeId,
    basePrice,
    distanceKm,
    estimatedDurationMin,
    passengerPrice,
    seatsRequested,
    rideType,
    scheduledAt,
  ];
}
