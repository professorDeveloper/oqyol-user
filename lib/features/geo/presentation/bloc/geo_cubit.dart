import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/district.dart';
import '../../domain/entities/region.dart';
import '../../domain/usecases/get_districts.dart';
import '../../domain/usecases/get_regions.dart';

enum GeoStatus { initial, loading, ready, failure }

class GeoState extends Equatable {
  final GeoStatus regionsStatus;
  final List<Region> regions;
  final String? regionsError;

  final Map<String, GeoStatus> districtsStatus;
  final Map<String, List<District>> districtsByRegion;
  final Map<String, String?> districtsError;

  const GeoState({
    this.regionsStatus = GeoStatus.initial,
    this.regions = const [],
    this.regionsError,
    this.districtsStatus = const {},
    this.districtsByRegion = const {},
    this.districtsError = const {},
  });

  GeoState copyWith({
    GeoStatus? regionsStatus,
    List<Region>? regions,
    String? regionsError,
    Map<String, GeoStatus>? districtsStatus,
    Map<String, List<District>>? districtsByRegion,
    Map<String, String?>? districtsError,
  }) {
    return GeoState(
      regionsStatus: regionsStatus ?? this.regionsStatus,
      regions: regions ?? this.regions,
      regionsError: regionsError,
      districtsStatus: districtsStatus ?? this.districtsStatus,
      districtsByRegion: districtsByRegion ?? this.districtsByRegion,
      districtsError: districtsError ?? this.districtsError,
    );
  }

  @override
  List<Object?> get props => [
        regionsStatus,
        regions,
        regionsError,
        districtsStatus,
        districtsByRegion,
        districtsError,
      ];
}

class GeoCubit extends Cubit<GeoState> {
  GeoCubit({required this.getRegions, required this.getDistricts})
      : super(const GeoState());

  final GetRegions getRegions;
  final GetDistricts getDistricts;

  Future<void> loadRegions({bool force = false}) async {
    if (!force && state.regionsStatus == GeoStatus.ready) return;
    if (state.regionsStatus == GeoStatus.loading) return;
    emit(state.copyWith(regionsStatus: GeoStatus.loading, regionsError: null));
    final result = await getRegions();
    result.when(
      success: (list) => emit(
        state.copyWith(
          regionsStatus: GeoStatus.ready,
          regions: list,
        ),
      ),
      failure: (e) => emit(
        state.copyWith(
          regionsStatus: GeoStatus.failure,
          regionsError: e.toString(),
        ),
      ),
    );
  }

  Future<void> loadDistricts(String regionId, {bool force = false}) async {
    final cachedStatus = state.districtsStatus[regionId];
    if (!force && cachedStatus == GeoStatus.ready) return;
    if (cachedStatus == GeoStatus.loading) return;

    final statusMap = Map<String, GeoStatus>.from(state.districtsStatus)
      ..[regionId] = GeoStatus.loading;
    final errorMap = Map<String, String?>.from(state.districtsError)
      ..[regionId] = null;
    emit(
      state.copyWith(districtsStatus: statusMap, districtsError: errorMap),
    );

    final result = await getDistricts(regionId);
    result.when(
      success: (list) {
        final newData = Map<String, List<District>>.from(state.districtsByRegion)
          ..[regionId] = list;
        final newStatus = Map<String, GeoStatus>.from(state.districtsStatus)
          ..[regionId] = GeoStatus.ready;
        emit(
          state.copyWith(
            districtsByRegion: newData,
            districtsStatus: newStatus,
          ),
        );
      },
      failure: (e) {
        final newStatus = Map<String, GeoStatus>.from(state.districtsStatus)
          ..[regionId] = GeoStatus.failure;
        final newError = Map<String, String?>.from(state.districtsError)
          ..[regionId] = e.toString();
        emit(
          state.copyWith(
            districtsStatus: newStatus,
            districtsError: newError,
          ),
        );
      },
    );
  }
}
