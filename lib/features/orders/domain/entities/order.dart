import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

enum OrderStatus {
  open,
  accepted,
  arrived,
  found,
  completed,
  cancelled,
  expired,
  disputed,
  unknown;

  static OrderStatus parse(String? s) {
    switch (s?.toUpperCase()) {
      case 'OPEN':
        return OrderStatus.open;
      case 'ACCEPTED':
        return OrderStatus.accepted;
      case 'ARRIVED':
        return OrderStatus.arrived;
      case 'FOUND':
        return OrderStatus.found;
      case 'COMPLETED':
        return OrderStatus.completed;
      case 'CANCELLED':
        return OrderStatus.cancelled;
      case 'EXPIRED':
        return OrderStatus.expired;
      case 'DISPUTED':
        return OrderStatus.disputed;
      default:
        return OrderStatus.unknown;
    }
  }

  String get wire {
    switch (this) {
      case OrderStatus.open:
        return 'OPEN';
      case OrderStatus.accepted:
        return 'ACCEPTED';
      case OrderStatus.arrived:
        return 'ARRIVED';
      case OrderStatus.found:
        return 'FOUND';
      case OrderStatus.completed:
        return 'COMPLETED';
      case OrderStatus.cancelled:
        return 'CANCELLED';
      case OrderStatus.expired:
        return 'EXPIRED';
      case OrderStatus.disputed:
        return 'DISPUTED';
      case OrderStatus.unknown:
        return 'UNKNOWN';
    }
  }

  // Backend uses FOUND as the terminal "successful trip" state — there is
  // no separate COMPLETED status. Anything past ARRIVED counts as terminal.
  bool get isActive => switch (this) {
        OrderStatus.open || OrderStatus.accepted || OrderStatus.arrived => true,
        _ => false,
      };

  bool get isTerminal => switch (this) {
        OrderStatus.found ||
        OrderStatus.completed ||
        OrderStatus.cancelled ||
        OrderStatus.expired ||
        OrderStatus.disputed =>
          true,
        _ => false,
      };

  bool get isSuccessful =>
      this == OrderStatus.found || this == OrderStatus.completed;
}

class OrderDriver extends Equatable {
  const OrderDriver({
    required this.id,
    required this.name,
    this.phone,
    this.rating,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String? phone;
  final double? rating;
  final String? avatarUrl;

  @override
  List<Object?> get props => [id, name, phone, rating, avatarUrl];
}

class OrderVehicle extends Equatable {
  const OrderVehicle({
    required this.model,
    this.color,
    this.plate,
    this.year,
  });

  final String model;
  final String? color;
  final String? plate;
  final int? year;

  @override
  List<Object?> get props => [model, color, plate, year];
}

class TripOrder extends Equatable {
  const TripOrder({
    required this.id,
    required this.status,
    this.fromRegionName,
    this.toRegionName,
    this.pickupAddress,
    this.dropoffAddress,
    this.pickup,
    this.dropoff,
    this.passengerPrice,
    this.seatsRequested = 1,
    this.rideType,
    this.createdAt,
    this.expiresAt,
    this.otpCode,
    this.driver,
    this.vehicle,
    this.ratedByMe = false,
  });

  final String id;
  final OrderStatus status;
  final String? fromRegionName;
  final String? toRegionName;
  final String? pickupAddress;
  final String? dropoffAddress;
  final LatLng? pickup;
  final LatLng? dropoff;
  final int? passengerPrice;
  final int seatsRequested;
  final String? rideType;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final String? otpCode;
  final OrderDriver? driver;
  final OrderVehicle? vehicle;
  final bool ratedByMe;

  @override
  List<Object?> get props => [
        id,
        status,
        fromRegionName,
        toRegionName,
        pickupAddress,
        dropoffAddress,
        pickup,
        dropoff,
        passengerPrice,
        seatsRequested,
        rideType,
        createdAt,
        expiresAt,
        otpCode,
        driver,
        vehicle,
        ratedByMe,
      ];
}

class DriverOffer extends Equatable {
  const DriverOffer({
    required this.id,
    required this.driver,
    required this.price,
    this.vehicle,
    this.etaMinutes,
  });

  final String id;
  final OrderDriver driver;
  final OrderVehicle? vehicle;
  final int price;
  final int? etaMinutes;

  @override
  List<Object?> get props => [id, driver, vehicle, price, etaMinutes];
}
