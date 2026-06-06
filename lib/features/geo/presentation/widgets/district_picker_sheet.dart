import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/district.dart';
import '../bloc/geo_cubit.dart';
import 'picker_sheet_chrome.dart';

Future<District?> showDistrictPickerSheet(
  BuildContext context, {
  required String regionId,
  String? selectedId,
}) {
  return showModalBottomSheet<District>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (_) => BlocProvider.value(
      value: sl<GeoCubit>(),
      child: _DistrictPickerSheet(
        regionId: regionId,
        selectedId: selectedId,
      ),
    ),
  );
}

class _DistrictPickerSheet extends StatefulWidget {
  const _DistrictPickerSheet({required this.regionId, this.selectedId});
  final String regionId;
  final String? selectedId;

  @override
  State<_DistrictPickerSheet> createState() => _DistrictPickerSheetState();
}

class _DistrictPickerSheetState extends State<_DistrictPickerSheet> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    context.read<GeoCubit>().loadDistricts(widget.regionId);
  }

  @override
  Widget build(BuildContext context) {
    return PickerSheetChrome(
      title: 'geo_pick_district'.tr(),
      onSearchChanged: (v) => setState(() => _query = v.trim()),
      builder: () {
        return BlocBuilder<GeoCubit, GeoState>(
          buildWhen: (a, b) =>
              a.districtsStatus[widget.regionId] !=
                  b.districtsStatus[widget.regionId] ||
              a.districtsByRegion[widget.regionId] !=
                  b.districtsByRegion[widget.regionId] ||
              a.districtsError[widget.regionId] !=
                  b.districtsError[widget.regionId],
          builder: (context, state) {
            final status = state.districtsStatus[widget.regionId];
            final list = state.districtsByRegion[widget.regionId] ?? const [];
            if (status == GeoStatus.loading && list.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child:
                      CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }
            if (status == GeoStatus.failure && list.isEmpty) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(32, 60, 32, 0),
                child: Column(
                  children: [
                    Icon(
                      PhosphorIconsRegular.warningCircle,
                      color: AppColors.error,
                      size: 36,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.districtsError[widget.regionId] ??
                          'error_unknown'.tr(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.charcoal,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => context.read<GeoCubit>().loadDistricts(
                            widget.regionId,
                            force: true,
                          ),
                      child: Text('retry'.tr()),
                    ),
                  ],
                ),
              );
            }
            final q = _query.toLowerCase();
            final filtered = q.isEmpty
                ? list
                : list.where((d) => d.name.toLowerCase().contains(q)).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
              children: [
                if (_query.isEmpty)
                  _SkipTile(onTap: () => Navigator.of(context).pop()),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 60, 32, 0),
                    child: Column(
                      children: [
                        Icon(
                          PhosphorIconsRegular.magnifyingGlass,
                          color: AppColors.lightGrey,
                          size: 36,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'geo_no_results'.tr(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...filtered.map(
                    (d) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: _DistrictTile(
                        district: d,
                        selected: widget.selectedId == d.id,
                        onTap: () => Navigator.of(context).pop(d),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SkipTile extends StatelessWidget {
  const _SkipTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.lightGrey),
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.xCircle,
                  size: 18,
                  color: AppColors.charcoal,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'home_district_any'.tr(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                ),
                Text(
                  'skip'.tr(),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DistrictTile extends StatelessWidget {
  const _DistrictTile({
    required this.district,
    required this.selected,
    required this.onTap,
  });

  final District district;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.mapPin,
                  size: 18,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  district.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.black,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  PhosphorIconsFill.checkCircle,
                  color: AppColors.primary,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
