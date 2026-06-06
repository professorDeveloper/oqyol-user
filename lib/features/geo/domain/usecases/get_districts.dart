import '../../../../core/result/result.dart';
import '../entities/district.dart';
import '../repositories/geo_repository.dart';

class GetDistricts {
  GetDistricts(this.repository);
  final GeoRepository repository;

  Future<Result<List<District>>> call(String regionId) =>
      repository.getDistricts(regionId);
}
