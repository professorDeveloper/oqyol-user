import '../../../../core/result/result.dart';
import '../entities/district.dart';
import '../entities/region.dart';

abstract class GeoRepository {
  Future<Result<List<Region>>> getRegions();

  Future<Result<List<District>>> getDistricts(String regionId);
}
