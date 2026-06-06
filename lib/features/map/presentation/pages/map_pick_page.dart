import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/mapbox_directions_service.dart';
import '../../data/mapbox_geocoding_service.dart';

class MapPickArgs {
  const MapPickArgs({
    this.initialA,
    this.initialB,
    this.initialAddressA,
    this.initialAddressB,
  });
  final LatLng? initialA;
  final LatLng? initialB;
  final String? initialAddressA;
  final String? initialAddressB;
}

class MapPickResult {
  const MapPickResult({
    required this.a,
    required this.b,
    this.addressA,
    this.addressB,
    this.distanceMeters,
    this.durationSeconds,
  });
  final LatLng a;
  final LatLng b;
  final String? addressA;
  final String? addressB;
  final double? distanceMeters;
  final double? durationSeconds;
}

enum _ActivePin { a, b }

class MapPickPage extends StatefulWidget {
  const MapPickPage({super.key, this.args});

  final MapPickArgs? args;

  @override
  State<MapPickPage> createState() => _MapPickPageState();
}

class _MapPickPageState extends State<MapPickPage> {
  static final LatLngBounds _uzBounds = LatLngBounds(
    const LatLng(37.0, 55.5),
    const LatLng(45.7, 73.3),
  );
  static const LatLng _uzCenter = LatLng(41.3775, 64.5853);

  final _mapController = MapController();
  final _directions = sl<MapboxDirectionsService>();
  final _geocoder = sl<MapboxGeocodingService>();

  // Search state.
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  Timer? _searchDebounce;
  int _searchReqId = 0;
  List<GeocodeResult> _searchResults = const [];
  bool _searching = false;
  bool _searchOpen = false;

  // Pin state (confirmed).
  LatLng? _a;
  LatLng? _b;
  String? _addressA;
  String? _addressB;
  _ActivePin _active = _ActivePin.a;
  // True once both pins are set and we're in the review/confirm state.
  // The fixed center pin is hidden in this state; tapping an A/B chip
  // re-enters editing and shows the center pin again.
  bool _editing = true;

  // Live center (drives center pin + bottom card).
  LatLng _center = _uzCenter;
  String? _centerAddress;
  bool _centerLoading = false;
  Timer? _centerDebounce;
  int _centerReqId = 0;

  // Misc.
  LatLng? _userLocation;
  bool _locating = false;

  List<LatLng> _route = const [];
  double? _routeDistance;
  double? _routeDuration;
  bool _routing = false;
  int _routeRequestId = 0;

  @override
  void initState() {
    super.initState();
    _a = widget.args?.initialA;
    _b = widget.args?.initialB;
    _addressA = widget.args?.initialAddressA;
    _addressB = widget.args?.initialAddressB;
    if (_a != null && _b == null) _active = _ActivePin.b;
    _center = _a ?? _uzCenter;
    _searchFocus.addListener(_onSearchFocusChange);
    if (_a != null && _b != null) {
      _editing = false;
      _fetchRoute();
    }
    // Initial reverse geocode for the starting center if it's meaningful.
    if (_a != null && _editing) _scheduleCenterReverseGeocode(_a!, immediate: true);
    // First-open auto-locate (only when no pins set yet — fresh map open).
    if (_a == null && _b == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToMyLocation());
    }
  }

  void _onSearchFocusChange() {
    if (_searchFocus.hasFocus && !_searchOpen) {
      setState(() => _searchOpen = true);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _centerDebounce?.cancel();
    _searchFocus.removeListener(_onSearchFocusChange);
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  bool _containsInUz(LatLng p) {
    return p.latitude >= _uzBounds.southWest.latitude &&
        p.latitude <= _uzBounds.northEast.latitude &&
        p.longitude >= _uzBounds.southWest.longitude &&
        p.longitude <= _uzBounds.northEast.longitude;
  }

  void _onMapEvent(MapEvent event) {
    // Track camera changes — when the user finishes a gesture, reverse-geocode.
    if (event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd ||
        event is MapEventScrollWheelZoom) {
      final c = event.camera.center;
      setState(() => _center = c);
      _scheduleCenterReverseGeocode(c);
    } else if (event is MapEventMove) {
      // Update center value while moving for live coords display, but no API.
      setState(() => _center = event.camera.center);
    }
  }

  void _scheduleCenterReverseGeocode(LatLng point, {bool immediate = false}) {
    _centerDebounce?.cancel();
    if (!_containsInUz(point)) {
      setState(() => _centerAddress = null);
      return;
    }
    setState(() => _centerLoading = true);
    Future<void> run() async {
      final reqId = ++_centerReqId;
      try {
        final res = await _geocoder.reverse(point);
        if (!mounted || reqId != _centerReqId) return;
        setState(() {
          // Combine title + subtitle so downstream code (e.g. region auto-
          // derive on Home) has the full administrative chain to match
          // against — "Andijon, Andijon viloyati, Uzbekistan".
          final parts = <String>[];
          if (res?.title.isNotEmpty == true) parts.add(res!.title);
          if (res?.subtitle.isNotEmpty == true) parts.add(res!.subtitle);
          _centerAddress = parts.isEmpty ? null : parts.join(', ');
          _centerLoading = false;
        });
      } catch (_) {
        if (!mounted || reqId != _centerReqId) return;
        setState(() => _centerLoading = false);
      }
    }

    if (immediate) {
      run();
    } else {
      _centerDebounce = Timer(const Duration(milliseconds: 450), run);
    }
  }

  void _confirmCurrentCenter() {
    if (!_containsInUz(_center)) {
      _toast('map_outside_uz'.tr());
      return;
    }
    final addr = _centerAddress;
    setState(() {
      if (_active == _ActivePin.a) {
        _a = _center;
        _addressA = addr;
        if (_b == null) _active = _ActivePin.b;
      } else {
        _b = _center;
        _addressB = addr;
        if (_a == null) _active = _ActivePin.a;
      }
      // When both pins are set, leave editing mode — hide center pin and
      // show the clean A→B review with the Confirm button.
      if (_a != null && _b != null) _editing = false;
    });
    if (_a != null && _b != null) _fetchRoute();
  }

  Future<void> _fetchRoute() async {
    if (_a == null || _b == null) return;
    final reqId = ++_routeRequestId;
    setState(() => _routing = true);
    try {
      final res = await _directions.getDriving(from: _a!, to: _b!);
      if (!mounted || reqId != _routeRequestId) return;
      setState(() {
        _route = res.points;
        _routeDistance = res.distanceMeters;
        _routeDuration = res.durationSeconds;
        _routing = false;
      });
      if (res.points.isNotEmpty) _fitRouteCamera(res.points);
    } catch (_) {
      if (!mounted || reqId != _routeRequestId) return;
      setState(() {
        _route = const [];
        _routing = false;
      });
    }
  }

  void _fitRouteCamera(List<LatLng> pts) {
    if (pts.length < 2) return;
    final bounds = LatLngBounds.fromPoints(pts);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(40, 140, 40, 320),
      ),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (!_searchOpen) setState(() => _searchOpen = true);
    if (query.isEmpty) {
      setState(() {
        _searchResults = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      final reqId = ++_searchReqId;
      try {
        final results = await _geocoder.search(
          query,
          proximity: _userLocation ?? _center,
        );
        if (!mounted || reqId != _searchReqId) return;
        setState(() {
          _searchResults = results;
          _searching = false;
        });
      } catch (_) {
        if (!mounted || reqId != _searchReqId) return;
        setState(() {
          _searchResults = const [];
          _searching = false;
        });
      }
    });
  }

  void _openSearch() {
    setState(() => _searchOpen = true);
    _searchFocus.requestFocus();
  }

  void _closeSearch() {
    _searchFocus.unfocus();
    setState(() {
      _searchOpen = false;
      _searchResults = const [];
      _searching = false;
      _searchCtrl.clear();
    });
  }

  void _onSelectSearch(GeocodeResult r) {
    final label = [r.title, r.subtitle].where((s) => s.isNotEmpty).join(', ');
    _closeSearch();
    _mapController.move(r.point, 15);
    setState(() {
      _center = r.point;
      _centerAddress = label;
      _centerLoading = false;
    });
  }

  Future<void> _goToMyLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _toast('map_location_denied'.tr());
        return;
      }
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _toast('map_location_service_off'.tr());
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final point = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      if (!_containsInUz(point)) {
        _toast('map_outside_uz'.tr());
        return;
      }
      setState(() => _userLocation = point);
      _mapController.move(point, 15);
      _scheduleCenterReverseGeocode(point, immediate: true);
    } catch (_) {
      _toast('error_unknown'.tr());
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontSize: 13)),
        duration: const Duration(milliseconds: 1600),
      ),
    );
  }

  void _confirmAndPop() {
    if (_a == null || _b == null) return;
    Navigator.of(context).pop(
      MapPickResult(
        a: _a!,
        b: _b!,
        addressA: _addressA,
        addressB: _addressB,
        distanceMeters: _routeDistance,
        durationSeconds: _routeDuration,
      ),
    );
  }

  void _switchMode(_ActivePin mode) {
    setState(() {
      _active = mode;
      _editing = true;
    });
    final target = mode == _ActivePin.a ? _a : _b;
    final targetAddr = mode == _ActivePin.a ? _addressA : _addressB;
    if (target != null) {
      _mapController.move(target, 15);
      setState(() {
        _center = target;
        _centerAddress = targetAddr;
      });
    }
  }

  void _swapAB() {
    if (_a == null && _b == null) return;
    setState(() {
      final tmpPoint = _a;
      final tmpAddr = _addressA;
      _a = _b;
      _addressA = _addressB;
      _b = tmpPoint;
      _addressB = tmpAddr;
      _route = const [];
      _routeDistance = null;
      _routeDuration = null;
    });
    if (_a != null && _b != null) _fetchRoute();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: _RoundIconButton(
            icon: PhosphorIconsRegular.arrowLeft,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ),
        title: Text('map_pick_title'.tr()),
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        flexibleSpace: ClipRect(
          child: Container(color: Colors.white.withValues(alpha: 0.78)),
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: _a != null ? 14 : 6,
              minZoom: 5.5,
              maxZoom: 18,
              cameraConstraint: CameraConstraint.containCenter(
                bounds: _uzBounds,
              ),
              onMapEvent: _onMapEvent,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: ApiConstants.mapboxTileUrl(),
                userAgentPackageName: 'uz.oqyol.passenger',
                tileSize: 512,
                zoomOffset: -1,
                retinaMode: true,
              ),
              if (_route.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _route,
                      color: Colors.white,
                      strokeWidth: 9,
                    ),
                    Polyline(
                      points: _route,
                      color: AppColors.black,
                      strokeWidth: 5,
                    ),
                    Polyline(
                      points: _route,
                      color: AppColors.primary,
                      strokeWidth: 3,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (_userLocation != null)
                    Marker(
                      point: _userLocation!,
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      child: const _UserDot(),
                    ),
                  // Hide the set marker of the currently-active pin only
                  // while editing — when both are set and we're in the
                  // review state, show BOTH markers.
                  if (_a != null && !(_editing && _active == _ActivePin.a))
                    Marker(
                      point: _a!,
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      child: const _SetPinDot(
                        color: AppColors.success,
                        label: 'A',
                      ),
                    ),
                  if (_b != null && !(_editing && _active == _ActivePin.b))
                    Marker(
                      point: _b!,
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      child: const _SetPinDot(
                        color: AppColors.error,
                        label: 'B',
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Fixed center pin (the editing cursor) — only while editing.
          if (_editing)
            IgnorePointer(
              child: Center(
                child: _CenterPin(
                  color: _active == _ActivePin.a
                      ? AppColors.success
                      : AppColors.error,
                  label: _active == _ActivePin.a ? 'A' : 'B',
                ),
              ),
            ),

          // Search bar overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 70, 16, 0),
                child: _SearchBar(
                  controller: _searchCtrl,
                  focusNode: _searchFocus,
                  searching: _searching,
                  onChanged: _onSearchChanged,
                  onTap: _openSearch,
                  onClear: _closeSearch,
                  isOpen: _searchOpen,
                ),
              ),
            ),
          ),

          // Mode toggle (A/B chips with swap button)
          if (!_searchOpen)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 138, 16, 0),
                  child: _ModeToggle(
                    active: _active,
                    aSet: _a != null,
                    bSet: _b != null,
                    onPickA: () => _switchMode(_ActivePin.a),
                    onPickB: () => _switchMode(_ActivePin.b),
                    onSwap: (_a != null || _b != null) ? _swapAB : null,
                  ),
                ),
              ),
            ),

          // My location FAB
          if (!_searchOpen)
            Positioned(
              right: 16,
              bottom: 240,
              child: _RoundIconButton(
                icon: _locating
                    ? PhosphorIconsRegular.spinner
                    : PhosphorIconsRegular.crosshair,
                onTap: _goToMyLocation,
              ),
            ),

          // Zoom in/out FABs
          if (!_searchOpen)
            Positioned(
              right: 16,
              bottom: 304,
              child: Column(
                children: [
                  _RoundIconButton(
                    icon: PhosphorIconsRegular.plus,
                    onTap: () {
                      final c = _mapController.camera;
                      _mapController.move(c.center, (c.zoom + 1).clamp(5.5, 18));
                    },
                  ),
                  const SizedBox(height: 8),
                  _RoundIconButton(
                    icon: PhosphorIconsRegular.minus,
                    onTap: () {
                      final c = _mapController.camera;
                      _mapController.move(c.center, (c.zoom - 1).clamp(5.5, 18));
                    },
                  ),
                ],
              ),
            ),

          // Search results panel — shown whenever search is open and
          // either results, searching, or the user typed something.
          if (_searchOpen &&
              (_searchResults.isNotEmpty ||
                  _searching ||
                  _searchCtrl.text.trim().isNotEmpty))
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 138, 16, 0),
                  child: _SearchResultsPanel(
                    results: _searchResults,
                    searching: _searching,
                    onSelect: _onSelectSearch,
                  ),
                ),
              ),
            ),

          // Bottom card
          if (!_searchOpen)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: SafeArea(
                top: false,
                child: _BottomCard(
                  active: _active,
                  centerAddress: _centerAddress,
                  centerLoading: _centerLoading,
                  insideUz: _containsInUz(_center),
                  a: _a,
                  b: _b,
                  addressA: _addressA,
                  addressB: _addressB,
                  routing: _routing,
                  distanceMeters: _routeDistance,
                  durationSeconds: _routeDuration,
                  onSetCenter: _confirmCurrentCenter,
                  onConfirm: _a != null && _b != null ? _confirmAndPop : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Pin head
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        // Pin stem
        Container(width: 2, height: 14, color: AppColors.black),
        // Ground dot
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.black,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
      ],
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({
    required this.active,
    required this.aSet,
    required this.bSet,
    required this.onPickA,
    required this.onPickB,
    required this.onSwap,
  });

  final _ActivePin active;
  final bool aSet;
  final bool bSet;
  final VoidCallback onPickA;
  final VoidCallback onPickB;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                _chip(
                  label: 'map_pick_a'.tr(),
                  isActive: active == _ActivePin.a,
                  isSet: aSet,
                  color: AppColors.success,
                  onTap: onPickA,
                ),
                Container(width: 1, height: 24, color: AppColors.lightGrey),
                _chip(
                  label: 'map_pick_b'.tr(),
                  isActive: active == _ActivePin.b,
                  isSet: bSet,
                  color: AppColors.error,
                  onTap: onPickB,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Swap A ↔ B
        Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onSwap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                PhosphorIconsRegular.arrowsDownUp,
                size: 18,
                color: onSwap != null ? AppColors.black : AppColors.lightGrey,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required bool isActive,
    required bool isSet,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: isActive ? AppColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isSet ? color : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 1.5),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  color: isActive ? AppColors.black : AppColors.charcoal,
                ),
              ),
              if (isSet) ...[
                const SizedBox(width: 6),
                Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 14,
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.searching,
    required this.onChanged,
    required this.onTap,
    required this.onClear,
    required this.isOpen,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool searching;
  final ValueChanged<String> onChanged;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIconsRegular.magnifyingGlass,
            size: 20,
            color: AppColors.black,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onTap: onTap,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              cursorColor: AppColors.black,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText: 'Search address or place…',
                hintStyle: const TextStyle(
                  fontSize: 15,
                  color: AppColors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (searching)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.black,
                ),
              ),
            )
          else if (controller.text.isNotEmpty || isOpen)
            Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onClear,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIconsRegular.x,
                    size: 14,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchResultsPanel extends StatelessWidget {
  const _SearchResultsPanel({
    required this.results,
    required this.searching,
    required this.onSelect,
  });

  final List<GeocodeResult> results;
  final bool searching;
  final ValueChanged<GeocodeResult> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 360),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: results.isEmpty && !searching
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'geo_no_results'.tr(),
                style: const TextStyle(fontSize: 13, color: AppColors.grey),
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: results.length,
              separatorBuilder: (_, _) => Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                color: AppColors.lightGrey,
              ),
              itemBuilder: (context, i) {
                final r = results[i];
                return InkWell(
                  onTap: () => onSelect(r),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.mapPin,
                          size: 16,
                          color: AppColors.charcoal,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.black,
                                ),
                              ),
                              if (r.subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  r.subtitle,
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
                );
              },
            ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, size: 18, color: AppColors.black),
        ),
      ),
    );
  }
}

class _UserDot extends StatelessWidget {
  const _UserDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A73E8).withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: const Color(0xFF1A73E8),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetPinDot extends StatelessWidget {
  const _SetPinDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _BottomCard extends StatelessWidget {
  const _BottomCard({
    required this.active,
    required this.centerAddress,
    required this.centerLoading,
    required this.insideUz,
    required this.a,
    required this.b,
    required this.addressA,
    required this.addressB,
    required this.routing,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.onSetCenter,
    required this.onConfirm,
  });

  final _ActivePin active;
  final String? centerAddress;
  final bool centerLoading;
  final bool insideUz;
  final LatLng? a;
  final LatLng? b;
  final String? addressA;
  final String? addressB;
  final bool routing;
  final double? distanceMeters;
  final double? durationSeconds;
  final VoidCallback onSetCenter;
  final VoidCallback? onConfirm;

  String? _fmtDistance() {
    final m = distanceMeters;
    if (m == null) return null;
    if (m < 1000) return '${m.round()} m';
    return '${(m / 1000).toStringAsFixed(m < 10000 ? 1 : 0)} km';
  }

  String? _fmtDuration() {
    final s = durationSeconds;
    if (s == null) return null;
    final total = s ~/ 60;
    if (total < 60) return '$total min';
    final h = total ~/ 60;
    final m = total % 60;
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final dist = _fmtDistance();
    final dur = _fmtDuration();
    final activeIsA = active == _ActivePin.a;
    final activeColor = activeIsA ? AppColors.success : AppColors.error;
    final activeLabel = activeIsA
        ? 'map_pick_a'.tr()
        : 'map_pick_b'.tr();
    final setLabel = activeIsA
        ? 'Set as pickup'
        : 'Set as destination';
    final addressText = !insideUz
        ? 'map_outside_uz'.tr()
        : centerLoading
            ? 'Resolving address…'
            : (centerAddress ?? 'Drag the map to choose');

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Editing row — what's at the center pin
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: activeColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  activeIsA ? 'A' : 'B',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      addressText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: insideUz ? AppColors.black : AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: insideUz ? onSetCenter : null,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                disabledBackgroundColor: AppColors.lightGrey,
                disabledForegroundColor: AppColors.grey,
              ),
              child: Text(
                setLabel,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (a != null && b != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.path,
                    size: 14,
                    color: AppColors.charcoal,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: routing
                        ? Text(
                            'map_routing'.tr(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.grey,
                            ),
                          )
                        : Text(
                            dist != null && dur != null
                                ? '$dist · $dur'
                                : 'map_no_route'.tr(),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.black,
                            ),
                          ),
                  ),
                  if (routing)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.charcoal,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: OutlinedButton(
                onPressed: onConfirm,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  side: const BorderSide(color: AppColors.black, width: 1.5),
                  foregroundColor: AppColors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'confirm'.tr(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
