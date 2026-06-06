import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../map/data/mapbox_geocoding_service.dart';

enum SinglePinMode { pickup, dropoff }

typedef SinglePinConfirm = Future<void> Function(LatLng point, String address);

class SinglePinMapPage extends StatefulWidget {
  const SinglePinMapPage({
    super.key,
    required this.mode,
    this.initialPoint,
    this.initialAddress,
    this.onConfirm,
  });

  final SinglePinMode mode;
  final LatLng? initialPoint;
  final String? initialAddress;

  /// Optional async hook for the caller. If null, the page pops with a
  /// `(LatLng, String)` record. If provided, the page calls this and then
  /// the page itself does not pop — the caller is in charge of navigation.
  final SinglePinConfirm? onConfirm;

  @override
  State<SinglePinMapPage> createState() => _SinglePinMapPageState();
}

class _SinglePinMapPageState extends State<SinglePinMapPage> {
  static final LatLngBounds _uzBounds = LatLngBounds(
    const LatLng(37.0, 55.5),
    const LatLng(45.7, 73.3),
  );
  static const LatLng _uzCenter = LatLng(41.3775, 64.5853);

  final _mapController = MapController();
  final _geocoder = sl<MapboxGeocodingService>();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  LatLng _center = _uzCenter;
  String? _address;
  bool _resolving = false;
  Timer? _debounce;
  int _reqId = 0;

  bool _locating = false;
  bool _searching = false;
  List<GeocodeResult> _searchResults = const [];
  Timer? _searchDebounce;
  int _searchReqId = 0;
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialPoint != null) {
      _center = widget.initialPoint!;
      _address = widget.initialAddress;
    }
    _searchFocus.addListener(_onFocus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialPoint != null) {
        _mapController.move(widget.initialPoint!, 15);
        if (_address == null) _scheduleReverse(widget.initialPoint!);
      } else {
        _goToMyLocation();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchDebounce?.cancel();
    _searchFocus.removeListener(_onFocus);
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  bool _inUz(LatLng p) =>
      p.latitude >= _uzBounds.southWest.latitude &&
      p.latitude <= _uzBounds.northEast.latitude &&
      p.longitude >= _uzBounds.southWest.longitude &&
      p.longitude <= _uzBounds.northEast.longitude;

  void _onFocus() {
    if (_searchFocus.hasFocus && !_searchOpen) {
      setState(() => _searchOpen = true);
    }
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd ||
        event is MapEventScrollWheelZoom) {
      final c = event.camera.center;
      setState(() => _center = c);
      _scheduleReverse(c);
    } else if (event is MapEventMove) {
      setState(() => _center = event.camera.center);
    }
  }

  void _scheduleReverse(LatLng p) {
    _debounce?.cancel();
    if (!_inUz(p)) {
      setState(() => _address = null);
      return;
    }
    setState(() => _resolving = true);
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final id = ++_reqId;
      try {
        final res = await _geocoder.reverse(p);
        if (!mounted || id != _reqId) return;
        final parts = <String>[];
        if (res?.title.isNotEmpty == true) parts.add(res!.title);
        if (res?.subtitle.isNotEmpty == true) parts.add(res!.subtitle);
        setState(() {
          _address = parts.isEmpty ? null : parts.join(', ');
          _resolving = false;
        });
      } catch (_) {
        if (mounted && id == _reqId) setState(() => _resolving = false);
      }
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
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final point = LatLng(pos.latitude, pos.longitude);
      if (!mounted || !_inUz(point)) return;
      _mapController.move(point, 15);
      setState(() => _center = point);
      _scheduleReverse(point);
    } catch (_) {} finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final q = value.trim();
    if (!_searchOpen) setState(() => _searchOpen = true);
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
        final res = await _geocoder.search(q, proximity: _center);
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
      _address = label;
      _resolving = false;
    });
  }

  bool _confirming = false;

  Future<void> _confirm() async {
    if (!_inUz(_center) || _confirming) return;
    final addr = _address ?? 'Selected location';
    if (widget.onConfirm != null) {
      setState(() => _confirming = true);
      try {
        await widget.onConfirm!(_center, addr);
      } finally {
        if (mounted) setState(() => _confirming = false);
      }
    } else {
      Navigator.of(context).pop((_center, addr));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPickup = widget.mode == SinglePinMode.pickup;
    final pinColor = isPickup ? AppColors.success : AppColors.error;
    final pinIcon = isPickup ? PhosphorIconsFill.circle : PhosphorIconsFill.mapPin;
    final title = isPickup ? 'Pickup' : 'Destination';
    final cta = isPickup ? 'Set as pickup' : 'Confirm destination';

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: _RoundIcon(
            icon: PhosphorIconsRegular.arrowLeft,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ),
        title: Text(title),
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
              initialZoom: 14,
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
            ],
          ),
          // Fixed center pin
          IgnorePointer(
            child: Center(
              child: _CenterPin(color: pinColor, icon: pinIcon),
            ),
          ),
          // Search bar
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
                  isOpen: _searchOpen,
                  onChanged: _onSearchChanged,
                  onClear: _closeSearch,
                ),
              ),
            ),
          ),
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
                  padding: const EdgeInsets.fromLTRB(16, 134, 16, 0),
                  child: _SearchResultsPanel(
                    results: _searchResults,
                    searching: _searching,
                    onSelect: _onSelectSearch,
                  ),
                ),
              ),
            ),
          if (!_searchOpen)
            Positioned(
              right: 16,
              bottom: 220,
              child: _RoundIcon(
                icon: _locating
                    ? PhosphorIconsRegular.spinner
                    : PhosphorIconsRegular.crosshair,
                onTap: _goToMyLocation,
              ),
            ),
          if (!_searchOpen)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: SafeArea(
                top: false,
                child: Container(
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: pinColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(pinIcon,
                                size: 14, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.grey,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  !_inUz(_center)
                                      ? 'Pick a point inside Uzbekistan.'
                                      : _resolving
                                          ? 'Resolving address…'
                                          : (_address ??
                                              'Drag the map to choose'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _inUz(_center)
                                        ? AppColors.black
                                        : AppColors.error,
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
                        height: 50,
                        child: ElevatedButton(
                          onPressed: (_inUz(_center) && !_confirming)
                              ? _confirm
                              : null,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            disabledBackgroundColor: AppColors.lightGrey,
                            disabledForegroundColor: AppColors.grey,
                          ),
                          child: _confirming
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.onPrimary,
                                  ),
                                )
                              : Text(
                                  cta,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.color, required this.icon});
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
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
          child: Icon(icon, size: 18, color: Colors.white),
        ),
        Container(width: 2, height: 14, color: AppColors.black),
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

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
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

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.searching,
    required this.isOpen,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool searching;
  final bool isOpen;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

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
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              cursorColor: AppColors.black,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.symmetric(vertical: 4),
                hintText: 'Search address or place…',
                hintStyle: TextStyle(
                  fontSize: 15,
                  color: AppColors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (searching)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.black,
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
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No matches found.',
                style: TextStyle(fontSize: 13, color: AppColors.grey),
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
              itemBuilder: (_, i) {
                final r = results[i];
                return InkWell(
                  onTap: () => onSelect(r),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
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
