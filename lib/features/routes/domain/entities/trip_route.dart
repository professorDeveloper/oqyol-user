import 'package:equatable/equatable.dart';

class TripRoute extends Equatable {
  const TripRoute({
    required this.id,
    required this.fromRegionId,
    required this.fromRegionName,
    required this.toRegionId,
    required this.toRegionName,
    this.distanceKm,
    this.estimatedMinutes,
    this.basePrice,
  });

  final String id;
  final String fromRegionId;
  final String fromRegionName;
  final String toRegionId;
  final String toRegionName;
  final double? distanceKm;
  final int? estimatedMinutes;
  final int? basePrice;

  @override
  List<Object?> get props => [
    id,
    fromRegionId,
    fromRegionName,
    toRegionId,
    toRegionName,
    distanceKm,
    estimatedMinutes,
    basePrice,
  ];
}
