import '../../../../core/result/result.dart';
import '../entities/trip_route.dart';

abstract class RoutesRepository {
  Future<Result<List<TripRoute>>> search({
    required String fromRegionId,
    required String toRegionId,
  });
}
