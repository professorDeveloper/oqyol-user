import '../../../../core/result/result.dart';
import '../entities/trip_route.dart';
import '../repositories/routes_repository.dart';

class SearchRoutes {
  SearchRoutes(this._repo);
  final RoutesRepository _repo;

  Future<Result<List<TripRoute>>> call({
    required String fromRegionId,
    required String toRegionId,
  }) =>
      _repo.search(fromRegionId: fromRegionId, toRegionId: toRegionId);
}
