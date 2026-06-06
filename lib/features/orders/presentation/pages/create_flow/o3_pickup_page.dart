import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/routing/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../geo/presentation/bloc/geo_cubit.dart';
import '../../../../home_address/domain/entities/home_address.dart';
import '../../../../home_address/presentation/bloc/home_address_cubit.dart';
import '../../../../map/data/mapbox_geocoding_service.dart';
import '../../../domain/entities/order_draft.dart';
import '../../bloc/order_draft_cubit.dart';
import '_region_match.dart';

enum _PickupSource { home, gps, map }

class O3PickupPage extends StatefulWidget {
  const O3PickupPage({super.key});

  @override
  State<O3PickupPage> createState() => _O3PickupPageState();
}

class _O3PickupPageState extends State<O3PickupPage> {
  _PickupSource? _selected;
  bool _locatingGps = false;
  String? _gpsError;

  @override
  void initState() {
    super.initState();
    final home = sl<HomeAddressCubit>().state;
    final draft = sl<OrderDraftCubit>().state;
    // Default: home > existing draft pickup > auto GPS.
    if (draft.pickup == null && home != null) {
      _applyHome(home);
      _selected = _PickupSource.home;
    } else if (draft.pickup != null) {
      _selected = _PickupSource.map;
    } else {
      // No home, no draft pickup — try GPS automatically per spec §5.2.
      WidgetsBinding.instance.addPostFrameCallback((_) => _useGps());
    }
  }

  void _applyHome(HomeAddress addr) {
    final draft = sl<OrderDraftCubit>();
    draft.setPickup(addr.point, addr.address);
    if (addr.regionId != null && addr.regionName != null) {
      draft.setFromRegion(id: addr.regionId!, name: addr.regionName!);
    } else {
      final match = matchRegionFromAddress(
        addr.address,
        sl<GeoCubit>().state.regions,
      );
      if (match != null) {
        draft.setFromRegion(id: match.id, name: match.name);
      }
    }
  }

  Future<void> _useGps() async {
    if (_locatingGps) return;
    setState(() {
      _locatingGps = true;
      _gpsError = null;
    });
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() => _gpsError = 'Location permission denied.');
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _gpsError = 'Turn on location services.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final point = LatLng(pos.latitude, pos.longitude);
      String address = 'Current location';
      try {
        final geo = sl<MapboxGeocodingService>();
        final res = await geo.reverse(point);
        final parts = <String>[];
        if (res?.title.isNotEmpty == true) parts.add(res!.title);
        if (res?.subtitle.isNotEmpty == true) parts.add(res!.subtitle);
        if (parts.isNotEmpty) address = parts.join(', ');
      } catch (_) {}
      if (!mounted) return;
      final draft = sl<OrderDraftCubit>();
      draft.setPickup(point, address);
      final match = matchRegionFromAddress(
        address,
        sl<GeoCubit>().state.regions,
      );
      if (match != null) {
        draft.setFromRegion(id: match.id, name: match.name);
      }
      setState(() => _selected = _PickupSource.gps);
    } catch (_) {
      if (mounted) setState(() => _gpsError = 'Could not get GPS.');
    } finally {
      if (mounted) setState(() => _locatingGps = false);
    }
  }

  Future<void> _pickOnMap() async {
    final result = await context.push<dynamic>(
      RouteNames.createOrderPickupMap,
    );
    if (!mounted) return;
    if (result is (LatLng, String)) {
      final (point, address) = result;
      final draft = sl<OrderDraftCubit>();
      draft.setPickup(point, address);
      final match = matchRegionFromAddress(
        address,
        sl<GeoCubit>().state.regions,
      );
      if (match != null) {
        draft.setFromRegion(id: match.id, name: match.name);
      }
      setState(() => _selected = _PickupSource.map);
    }
  }

  void _continue() {
    final draft = sl<OrderDraftCubit>().state;
    if (draft.pickup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pick where you are starting from.'),
          duration: Duration(milliseconds: 1500),
        ),
      );
      return;
    }
    if (draft.fromRegionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              "Couldn't detect your region — try picking on the map."),
          duration: Duration(milliseconds: 2000),
        ),
      );
      return;
    }
    if (draft.fromRegionId == draft.toRegionId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Same-region trips are not supported yet. Pick a different destination.'),
          duration: Duration(milliseconds: 2200),
        ),
      );
      return;
    }
    context.push(RouteNames.createOrderConfirm);
  }

  @override
  Widget build(BuildContext context) {
    final homeAddress = sl<HomeAddressCubit>().state;
    return BlocBuilder<OrderDraftCubit, OrderDraft>(
      bloc: sl<OrderDraftCubit>(),
      builder: (context, draft) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Where from?'),
            centerTitle: false,
            titleTextStyle: const TextStyle(
              color: AppColors.black,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                if (draft.toRegionName != null)
                  _DropoffPreview(
                    address: draft.dropoffAddress ?? draft.toRegionName!,
                    regionName: draft.toRegionName!,
                  ),
                const SizedBox(height: 16),
                if (homeAddress != null)
                  _PickupOption(
                    icon: PhosphorIconsFill.house,
                    label: 'Home',
                    subtitle: homeAddress.address,
                    selected: _selected == _PickupSource.home,
                    onTap: () {
                      _applyHome(homeAddress);
                      setState(() => _selected = _PickupSource.home);
                    },
                  ),
                if (homeAddress != null) const SizedBox(height: 10),
                _PickupOption(
                  icon: PhosphorIconsRegular.crosshair,
                  label: 'Current location',
                  subtitle:
                      _gpsError ?? (_selected == _PickupSource.gps
                          ? (draft.pickupAddress ?? 'Using GPS')
                          : 'Use my GPS'),
                  selected: _selected == _PickupSource.gps,
                  loading: _locatingGps,
                  danger: _gpsError != null,
                  onTap: _useGps,
                ),
                const SizedBox(height: 10),
                _PickupOption(
                  icon: PhosphorIconsRegular.mapTrifold,
                  label: 'Choose on map',
                  subtitle: _selected == _PickupSource.map
                      ? (draft.pickupAddress ?? 'Pin set')
                      : 'Drop a pin manually',
                  selected: _selected == _PickupSource.map,
                  onTap: _pickOnMap,
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _continue,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(PhosphorIconsRegular.arrowRight, size: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DropoffPreview extends StatelessWidget {
  const _DropoffPreview({required this.address, required this.regionName});
  final String address;
  final String regionName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIconsFill.mapPin,
              size: 16,
              color: AppColors.error,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Going to',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.black,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickupOption extends StatelessWidget {
  const _PickupOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.loading = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool loading;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.15)
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.lightGrey,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.black,
                        ),
                      )
                    : Icon(icon, size: 18, color: AppColors.black),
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
                        fontWeight: FontWeight.w800,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: danger ? AppColors.error : AppColors.charcoal,
                        fontWeight:
                            danger ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 22,
                  color: AppColors.black,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
