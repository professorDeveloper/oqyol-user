import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/routing/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../geo/domain/entities/region.dart';
import '../../../../geo/presentation/bloc/geo_cubit.dart';
import '../../../../home_address/domain/entities/home_address.dart';
import '../../../../home_address/presentation/bloc/home_address_cubit.dart';
import '../../../../map/data/mapbox_geocoding_service.dart';
import '../../../data/recent_destinations_storage.dart';
import '../../bloc/order_draft_cubit.dart';
import '_region_match.dart';

class O1DestinationPage extends StatefulWidget {
  const O1DestinationPage({super.key});

  @override
  State<O1DestinationPage> createState() => _O1DestinationPageState();
}

class _O1DestinationPageState extends State<O1DestinationPage> {
  final _searchCtrl = TextEditingController();
  final _geocoder = sl<MapboxGeocodingService>();
  String _query = '';
  Timer? _searchDebounce;
  int _searchReqId = 0;
  bool _searching = false;
  List<GeocodeResult> _searchResults = const [];

  late List<RecentDestination> _recent;

  @override
  void initState() {
    super.initState();
    sl<GeoCubit>().loadRegions();
    _recent = sl<RecentDestinationsStorage>().read();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _pickRegion(Region r) {
    // Region selected from list — no map pin required. Skip O2.
    sl<OrderDraftCubit>().setToRegion(id: r.id, name: r.name);
    context.pushReplacement(RouteNames.createOrderPickup);
  }

  void _useSavedAddress(HomeAddress addr) {
    final draft = sl<OrderDraftCubit>();
    draft.setDropoff(addr.point, addr.address);
    if (addr.regionId != null && addr.regionName != null) {
      draft.setToRegion(id: addr.regionId!, name: addr.regionName!);
    } else {
      final match =
          matchRegionFromAddress(addr.address, sl<GeoCubit>().state.regions);
      if (match != null) draft.setToRegion(id: match.id, name: match.name);
    }
    context.pushReplacement(RouteNames.createOrderPickup);
  }

  void _useRecent(RecentDestination r) {
    final draft = sl<OrderDraftCubit>();
    draft.setDropoff(r.point, r.address);
    if (r.regionId != null && r.regionName != null) {
      draft.setToRegion(id: r.regionId!, name: r.regionName!);
    } else {
      final match =
          matchRegionFromAddress(r.address, sl<GeoCubit>().state.regions);
      if (match != null) draft.setToRegion(id: match.id, name: match.name);
    }
    context.pushReplacement(RouteNames.createOrderPickup);
  }

  void _pickOnMap() {
    context.push(RouteNames.createOrderDropoffMap);
  }

  void _onSearchResult(GeocodeResult r) {
    final draft = sl<OrderDraftCubit>();
    final address =
        [r.title, r.subtitle].where((s) => s.isNotEmpty).join(', ');
    draft.setDropoff(r.point, address);
    final match =
        matchRegionFromAddress(address, sl<GeoCubit>().state.regions);
    if (match != null) {
      draft.setToRegion(id: match.id, name: match.name);
    }
    context.pushReplacement(RouteNames.createOrderPickup);
  }

  void _onQueryChanged(String value) {
    _searchDebounce?.cancel();
    final q = value.trim();
    setState(() => _query = q);
    if (q.isEmpty) {
      setState(() {
        _searchResults = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      final id = ++_searchReqId;
      try {
        final res = await _geocoder.search(q, limit: 8);
        if (!mounted || id != _searchReqId) return;
        setState(() {
          _searchResults = res;
          _searching = false;
        });
      } catch (_) {
        if (!mounted || id != _searchReqId) return;
        setState(() {
          _searchResults = const [];
          _searching = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Where to?'),
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      body: BlocProvider.value(
        value: sl<GeoCubit>(),
        child: BlocBuilder<GeoCubit, GeoState>(
          builder: (context, geoState) {
            final regions = geoState.regions;
            final q = _query.toLowerCase();
            final filtered = q.isEmpty
                ? regions
                : regions
                    .where((r) => r.name.toLowerCase().contains(q))
                    .toList();
            final homeAddress = sl<HomeAddressCubit>().state;
            final searchingMode = _query.isNotEmpty;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _SearchBox(
                  controller: _searchCtrl,
                  searching: _searching,
                  onChanged: _onQueryChanged,
                  onClear: () {
                    _searchCtrl.clear();
                    _onQueryChanged('');
                  },
                ),
                const SizedBox(height: 14),
                if (searchingMode) ...[
                  if (_searching && _searchResults.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (_searchResults.isEmpty)
                    Column(
                      children: [
                        // Show region matches too when typing.
                        if (filtered.isNotEmpty) ...[
                          const _SectionHeader('Regions'),
                          const SizedBox(height: 6),
                          ...filtered.map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: _RegionTile(
                                region: r,
                                onTap: () => _pickRegion(r),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],
                        const _Empty(),
                      ],
                    )
                  else
                    Column(
                      children: [
                        if (filtered.isNotEmpty) ...[
                          const _SectionHeader('Regions'),
                          const SizedBox(height: 6),
                          ...filtered.take(3).map(
                                (r) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: _RegionTile(
                                    region: r,
                                    onTap: () => _pickRegion(r),
                                  ),
                                ),
                              ),
                          const SizedBox(height: 18),
                        ],
                        const _SectionHeader('Places'),
                        const SizedBox(height: 6),
                        ..._searchResults.map(
                          (r) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _PlaceTile(
                              result: r,
                              onTap: () => _onSearchResult(r),
                            ),
                          ),
                        ),
                      ],
                    ),
                ] else ...[
                  _PickOnMapTile(onTap: _pickOnMap),
                  if (_recent.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const _SectionHeader('Recent'),
                    const SizedBox(height: 6),
                    ..._recent.map(
                      (r) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _SavedPlaceTile(
                          icon: PhosphorIconsRegular.clockCounterClockwise,
                          label: r.address.split(',').first,
                          subtitle: r.address,
                          onTap: () => _useRecent(r),
                        ),
                      ),
                    ),
                  ],
                  if (homeAddress != null) ...[
                    const SizedBox(height: 18),
                    const _SectionHeader('Saved'),
                    const SizedBox(height: 6),
                    _SavedPlaceTile(
                      icon: PhosphorIconsFill.house,
                      label: 'Home',
                      subtitle: homeAddress.address,
                      onTap: () => _useSavedAddress(homeAddress),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const _SectionHeader('Regions'),
                  const SizedBox(height: 6),
                  if (geoState.regionsStatus == GeoStatus.loading &&
                      regions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (geoState.regionsStatus == GeoStatus.failure &&
                      regions.isEmpty)
                    _Failure(
                      message: geoState.regionsError ?? 'Failed to load',
                      onRetry: () => sl<GeoCubit>().loadRegions(force: true),
                    )
                  else if (filtered.isEmpty)
                    const _Empty()
                  else
                    ...filtered.map(
                      (r) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: _RegionTile(
                          region: r,
                          onTap: () => _pickRegion(r),
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.controller,
    required this.searching,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final bool searching;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIconsRegular.magnifyingGlass,
            size: 18,
            color: AppColors.charcoal,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              cursorColor: AppColors.black,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.black,
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 4),
                hintText: 'Search address or region…',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: AppColors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (searching)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.black,
              ),
            )
          else if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              behavior: HitTestBehavior.opaque,
              child: Icon(
                PhosphorIconsRegular.x,
                size: 16,
                color: AppColors.grey,
              ),
            ),
        ],
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.result, required this.onTap});
  final GeocodeResult result;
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  PhosphorIconsRegular.mapPin,
                  size: 16,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black,
                      ),
                    ),
                    if (result.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        result.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickOnMapTile extends StatelessWidget {
  const _PickOnMapTile({required this.onTap});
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
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lightGrey),
                ),
                child: Icon(
                  PhosphorIconsRegular.mapTrifold,
                  size: 16,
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

class _SavedPlaceTile extends StatelessWidget {
  const _SavedPlaceTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppColors.black),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 14,
                color: AppColors.lightGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegionTile extends StatelessWidget {
  const _RegionTile({required this.region, required this.onTap});
  final Region region;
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIconsRegular.mapTrifold,
                  size: 16,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  region.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                  ),
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 14,
                color: AppColors.lightGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.grey,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          'No matches.',
          style: TextStyle(fontSize: 13, color: AppColors.grey),
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            PhosphorIconsRegular.warning,
            size: 32,
            color: AppColors.error,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.charcoal),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
