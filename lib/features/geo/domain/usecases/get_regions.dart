import '../../../../core/result/result.dart';
import '../entities/region.dart';
import '../repositories/geo_repository.dart';

class GetRegions {
  GetRegions(this.repository);
  final GeoRepository repository;

  Future<Result<List<Region>>> call() => repository.getRegions();
}
