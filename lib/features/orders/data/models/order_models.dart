import 'package:latlong2/latlong.dart';

import '../../domain/entities/order.dart';

class TripOrderModel extends TripOrder {
  const TripOrderModel({
    required super.id,
    required super.status,
    super.fromRegionName,
    super.toRegionName,
    super.pickupAddress,
    super.dropoffAddress,
    super.pickup,
    super.dropoff,
    super.passengerPrice,
    super.seatsRequested,
    super.rideType,
    super.createdAt,
    super.expiresAt,
    super.otpCode,
    super.driver,
    super.vehicle,
    super.ratedByMe,
  });

  factory TripOrderModel.fromJson(Map<String, dynamic> j) {
    final fromRegion = j['fromRegion'] as Map?;
    final toRegion = j['toRegion'] as Map?;
    final route = j['route'] as Map?;
    final routeFromRegion = (route?['fromRegion'] as Map?) ?? fromRegion;
    final routeToRegion = (route?['toRegion'] as Map?) ?? toRegion;
    final driver = j['driver'] as Map?;
    final vehicle = j['vehicle'] as Map?;
    // Backend can return nested `pickup: {lat,lng,address}` or flat fields.
    final pickupObj = j['pickup'] as Map?;
    final dropoffObj = j['dropoff'] as Map?;

    return TripOrderModel(
      id: (j['id'] ?? '').toString(),
      status: OrderStatus.parse(j['status']?.toString()),
      fromRegionName: routeFromRegion?['name']?.toString() ??
          j['fromRegionName']?.toString(),
      toRegionName: routeToRegion?['name']?.toString() ??
          j['toRegionName']?.toString(),
      pickupAddress: pickupObj?['address']?.toString() ??
          j['pickupAddress']?.toString(),
      dropoffAddress: dropoffObj?['address']?.toString() ??
          j['dropoffAddress']?.toString(),
      // Exact pickup pin yo'q bo'lsa — region markazidan fallback.
      pickup: _latLng(pickupObj, j, 'pickupLat', 'pickupLng',
              fallbackRegion: routeFromRegion) ??
          _latLng({}, j, 'pickupLat', 'pickupLng',
              fallbackRegion: routeFromRegion),
      dropoff: _latLng(dropoffObj, j, 'dropoffLat', 'dropoffLng',
              fallbackRegion: routeToRegion) ??
          _latLng({}, j, 'dropoffLat', 'dropoffLng',
              fallbackRegion: routeToRegion),
      passengerPrice: _toInt(j['passengerPrice'] ?? j['price']),
      seatsRequested: _toInt(j['seatsRequested']) ?? 1,
      rideType: j['rideType']?.toString(),
      createdAt: _parseDate(j['createdAt']),
      expiresAt: _parseDate(j['expiresAt']),
      otpCode: j['otpCode']?.toString() ?? j['otp']?.toString(),
      driver: driver == null
          ? null
          : OrderDriver(
              id: (driver['id'] ?? '').toString(),
              name: _composeDriverName(driver),
              phone: driver['phone']?.toString(),
              rating: _toDouble(driver['rating'] ?? driver['averageRating']),
              avatarUrl: driver['avatarUrl']?.toString(),
            ),
      vehicle: vehicle == null
          ? null
          : OrderVehicle(
              model: (vehicle['model'] ?? '').toString(),
              color: vehicle['color']?.toString(),
              plate:
                  (vehicle['plate'] ?? vehicle['plateNumber'])?.toString(),
              year: _toInt(vehicle['year']),
            ),
      ratedByMe: j['ratedByMe'] == true ||
          j['hasMyRating'] == true ||
          (j['rating'] != null),
    );
  }

  static LatLng? _latLng(
    Map? obj,
    Map<String, dynamic> root,
    String flatLatKey,
    String flatLngKey, {
    Map? fallbackRegion,
  }) {
    final lat = _toDouble(
        obj?['lat'] ?? root[flatLatKey] ?? fallbackRegion?['lat']);
    final lng = _toDouble(
        obj?['lng'] ?? root[flatLngKey] ?? fallbackRegion?['lng']);
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  static String _composeDriverName(Map d) {
    final first = d['firstName']?.toString() ?? '';
    final last = d['lastName']?.toString() ?? '';
    final compound = [first, last].where((s) => s.isNotEmpty).join(' ');
    if (compound.isNotEmpty) return compound;
    return d['name']?.toString() ?? 'Driver';
  }
}

class DriverOfferModel extends DriverOffer {
  const DriverOfferModel({
    required super.id,
    required super.driver,
    required super.price,
    super.vehicle,
    super.etaMinutes,
  });

  factory DriverOfferModel.fromJson(Map<String, dynamic> j) {
    final driver = (j['driver'] as Map?) ?? j;
    final vehicle = j['vehicle'] as Map?;
    return DriverOfferModel(
      id: (j['id'] ?? '').toString(),
      price: TripOrderModel._toInt(j['price'] ?? j['offerPrice']) ?? 0,
      etaMinutes: TripOrderModel._toInt(j['etaMinutes'] ?? j['eta']),
      driver: OrderDriver(
        id: (driver['id'] ?? '').toString(),
        name: TripOrderModel._composeDriverName(driver),
        phone: driver['phone']?.toString(),
        rating: TripOrderModel._toDouble(
          driver['rating'] ?? driver['averageRating'],
        ),
        avatarUrl: driver['avatarUrl']?.toString(),
      ),
      vehicle: vehicle == null
          ? null
          : OrderVehicle(
              model: (vehicle['model'] ?? '').toString(),
              color: vehicle['color']?.toString(),
              plate:
                  (vehicle['plate'] ?? vehicle['plateNumber'])?.toString(),
              year: TripOrderModel._toInt(vehicle['year']),
            ),
    );
  }
}
