import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/region.dart';
import '../bloc/geo_cubit.dart';
import 'picker_sheet_chrome.dart';

sealed class RegionPickResult {
  const RegionPickResult();
}

final class RegionPicked extends RegionPickResult {
  const RegionPicked(this.region);
  final Region region;
}

final class MapPickRequested extends RegionPickResult {
  const MapPickRequested();
}

Future<RegionPickResult?> showRegionPickerSheet(
  BuildContext context, {
  String? selectedId,
  bool offerMapPick = true,
}) {
  return showModalBottomSheet<RegionPickResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (_) => BlocProvider.value(
      value: sl<GeoCubit>(),
      child: _RegionPickerSheet(
        selectedId: selectedId,
        offerMapPick: offerMapPick,
      ),
    ),
  );
}

class _RegionPickerSheet extends StatefulWidget {
  const _RegionPickerSheet({this.selectedId, required this.offerMapPick});
  final String? selectedId;
  final bool offerMapPick;

  @override
  State<_RegionPickerSheet> createState() => _RegionPickerSheetState();
}

class _RegionPickerSheetState extends State<_RegionPickerSheet> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    context.read<GeoCubit>().loadRegions();
  }

  @override
  Widget build(BuildContext context) {
    return PickerSheetChrome(
      title: 'geo_pick_region'.tr(),
      onSearchChanged: (v) => setState(() => _query = v.trim()),
      builder: () {
        return BlocBuilder<GeoCubit, GeoState>(
          buildWhen: (a, b) =>
              a.regionsStatus != b.regionsStatus ||
              a.regions != b.regions ||
              a.regionsError != b.regionsError,
          builder: (context, state) {
            if (state.regionsStatus == GeoStatus.loading &&
                state.regions.isEmpty) {
              return const _SheetLoading();
            }
            if (state.regionsStatus == GeoStatus.failure &&
                state.regions.isEmpty) {
              return _SheetError(
                message: state.regionsError ?? 'error_unknown'.tr(),
                onRetry: () =>
                    context.read<GeoCubit>().loadRegions(force: true),
              );
            }
            final q = _query.toLowerCase();
            final filtered = q.isEmpty
                ? state.regions
                : state.regions
                    .where((r) => r.name.toLowerCase().contains(q))
                    .toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
              children: [
                if (widget.offerMapPick && _query.isEmpty) ...[
                  _MapPickTile(
                    onTap: () => Navigator.of(context).pop(
                      const MapPickRequested(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'geo_regions_header'.tr(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.grey,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (filtered.isEmpty)
                  _SheetEmpty(text: 'geo_no_results'.tr())
                else
                  ...filtered.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: _RegionTile(
                        region: r,
                        selected: widget.selectedId == r.id,
                        onTap: () => Navigator.of(context).pop(
                          RegionPicked(r),
                        ),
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

class _MapPickTile extends StatelessWidget {
  const _MapPickTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIconsRegular.mapTrifold,
                  size: 17,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'geo_choose_on_map'.tr(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'geo_choose_on_map_hint'.tr(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.arrowRight,
                size: 14,
                color: AppColors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegionTile extends StatelessWidget {
  const _RegionTile({
    required this.region,
    required this.selected,
    required this.onTap,
  });

  final Region region;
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lightGrey),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.mapPin,
                  size: 14,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  region.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: AppColors.black,
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.black,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIconsBold.check,
                    color: Colors.white,
                    size: 12,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetLoading extends StatelessWidget {
  const _SheetLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

class _SheetError extends StatelessWidget {
  const _SheetError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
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
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.charcoal,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onRetry,
            child: Text('retry'.tr()),
          ),
        ],
      ),
    );
  }
}

class _SheetEmpty extends StatelessWidget {
  const _SheetEmpty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}
