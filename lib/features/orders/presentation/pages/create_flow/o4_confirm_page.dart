import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/routing/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../geo/presentation/bloc/geo_cubit.dart';
import '../../bloc/my_orders_cubit.dart';
import '../../../../map/data/mapbox_directions_service.dart';
import '../../../data/recent_destinations_storage.dart';
import '../../../../routes/domain/entities/trip_route.dart';
import '../../../../routes/presentation/bloc/routes_cubit.dart';
import '../../../domain/entities/order_draft.dart';
import '../../bloc/create_order_cubit.dart';
import '../../bloc/order_draft_cubit.dart';

class O4ConfirmPage extends StatelessWidget {
  const O4ConfirmPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<OrderDraftCubit>()),
        BlocProvider(create: (_) => sl<RoutesCubit>()),
        BlocProvider(create: (_) => sl<CreateOrderCubit>()),
      ],
      child: const _O4View(),
    );
  }
}

class _O4View extends StatefulWidget {
  const _O4View();

  @override
  State<_O4View> createState() => _O4ViewState();
}

class _O4ViewState extends State<_O4View> {
  static const _formatStep = 1000;

  late final MapController _mapController;
  List<LatLng> _polyline = const [];
  bool _loadingRoutePolyline = false;
  bool _mapInitialised = false;
  StreamSubscription<GeoState>? _geoSub;

  // Route'siz holatda erkin narx kiritish uchun controller.
  final _freePriceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    final geoCubit = sl<GeoCubit>();
    geoCubit.loadRegions();
    final draft = sl<OrderDraftCubit>().state;
    if (draft.fromRegionId != null && draft.toRegionId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<RoutesCubit>().load(
              fromRegionId: draft.fromRegionId!,
              toRegionId: draft.toRegionId!,
            );
        _tryInitMap();
      });
    }
    // Re-try when regions become available (first entry race condition).
    _geoSub = geoCubit.stream.listen((_) {
      if (!_mapInitialised) _tryInitMap();
    });
  }

  @override
  void dispose() {
    _geoSub?.cancel();
    _freePriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _showActiveOrderDialog(BuildContext context) async {
    final goActive = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('You already have an active order'),
        content: const Text(
          'Finish or cancel your current trip before placing a new one.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: const Text('OK'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: const Text('Open active'),
          ),
        ],
      ),
    );
    if (goActive != true || !context.mounted) return;
    // Look up the active order id and navigate.
    final cubit = sl<MyOrdersCubit>();
    await cubit.load(
      statusFilter: const ['OPEN', 'ACCEPTED', 'ARRIVED'],
    );
    if (!context.mounted) return;
    final active = cubit.state.orders.isNotEmpty
        ? cubit.state.orders.first
        : null;
    if (active != null) {
      // Stack: [Home, OrderDetail] — back home'ga qaytaradi.
      context.go(RouteNames.home);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.push(RouteNames.orderDetail(active.id));
      });
    } else {
      context.go(RouteNames.home);
    }
  }

  Future<void> _pickScheduledAt(BuildContext context, DateTime? current) async {
    final now = DateTime.now();
    final initial = current ?? now.add(const Duration(minutes: 30));
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 14)),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !context.mounted) return;
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (picked.isBefore(now.add(const Duration(minutes: 5)))) {
      // Hozirgi vaqtdan juda yaqin — "Now" deb hisoblanadi.
      context.read<OrderDraftCubit>().setScheduledAt(null);
      return;
    }
    context.read<OrderDraftCubit>().setScheduledAt(picked);
  }

  String _formatScheduledAt(DateTime? dt) {
    if (dt == null) return 'Now';
    final local = dt.toLocal();
    final now = DateTime.now();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final sameDay = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    final tomorrow = now.add(const Duration(days: 1));
    final isTomorrow = local.year == tomorrow.year &&
        local.month == tomorrow.month &&
        local.day == tomorrow.day;
    if (sameDay) return 'Today · $hh:$mm';
    if (isTomorrow) return 'Tomorrow · $hh:$mm';
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    return '$dd.$mo · $hh:$mm';
  }

  /// Best-effort polyline + camera fit. Bails out (and stays uninitialised)
  /// if neither exact pin nor region centre is available yet — will retry
  /// when GeoCubit emits a new state.
  void _tryInitMap() {
    final draft = sl<OrderDraftCubit>().state;
    final p = _pickupPoint(draft);
    final d = _dropoffPoint(draft);
    if (p == null || d == null) return;
    _mapInitialised = true;
    _fetchPolyline(draft);
    // Defer to next frame so the FlutterMap has been laid out at least once.
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitToPins(draft));
  }

  /// Best-effort fallback: exact pin > region center > null.
  LatLng? _pickupPoint(OrderDraft draft) {
    if (draft.pickup != null) return draft.pickup;
    final regions = sl<GeoCubit>().state.regions;
    if (draft.fromRegionId == null) return null;
    for (final r in regions) {
      if (r.id == draft.fromRegionId) return r.center;
    }
    return null;
  }

  LatLng? _dropoffPoint(OrderDraft draft) {
    if (draft.dropoff != null) return draft.dropoff;
    final regions = sl<GeoCubit>().state.regions;
    if (draft.toRegionId == null) return null;
    for (final r in regions) {
      if (r.id == draft.toRegionId) return r.center;
    }
    return null;
  }

  Future<void> _fetchPolyline(OrderDraft draft) async {
    final p = _pickupPoint(draft);
    final d = _dropoffPoint(draft);
    if (p == null || d == null) return;
    setState(() => _loadingRoutePolyline = true);
    try {
      final res = await sl<MapboxDirectionsService>().getDriving(
        from: p,
        to: d,
      );
      if (!mounted) return;
      setState(() {
        _polyline = res.points;
        _loadingRoutePolyline = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRoutePolyline = false);
    }
  }

  void _fitToPins(OrderDraft draft) {
    final p = _pickupPoint(draft);
    final d = _dropoffPoint(draft);
    if (p == null || d == null) return;
    final bounds = LatLngBounds.fromPoints([p, d]);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(40, 80, 40, 60),
      ),
    );
  }

  String _formatPrice(int p) {
    final s = p.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      buf.write(s[i]);
      final left = s.length - i - 1;
      if (left > 0 && left % 3 == 0) buf.write(' ');
    }
    return buf.toString();
  }

  void _onRouteResolved(List<TripRoute> routes) {
    if (routes.isEmpty) return;
    final cur = sl<OrderDraftCubit>().state;
    final r = routes.first;
    if (cur.routeId == r.id) return;
    sl<OrderDraftCubit>().selectRoute(
      routeId: r.id,
      basePrice: r.basePrice ?? 0,
      distanceKm: r.distanceKm,
      estimatedDurationMin: r.estimatedMinutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Trip details'),
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      body: BlocConsumer<CreateOrderCubit, CreateOrderState>(
        listener: (context, state) async {
          if (state.status == CreateOrderStatus.success &&
              state.createdOrderId != null) {
            // Save the just-confirmed dropoff to recent destinations.
            final draft = sl<OrderDraftCubit>().state;
            if (draft.dropoff != null &&
                (draft.dropoffAddress?.isNotEmpty ?? false)) {
              await sl<RecentDestinationsStorage>().add(
                RecentDestination(
                  point: draft.dropoff!,
                  address: draft.dropoffAddress!,
                  regionId: draft.toRegionId,
                  regionName: draft.toRegionName,
                  savedAt: DateTime.now(),
                ),
              );
            }
            sl<OrderDraftCubit>().reset();
            if (!context.mounted) return;
            // Stack'ni create-flow'dan tozalab Home → OrderDetail qilamiz —
            // shunda foydalanuvchi back bosganda Home'ga qaytadi (O4'ga emas).
            final createdId = state.createdOrderId!;
            context.go(RouteNames.home);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              context.push(RouteNames.orderDetail(createdId));
            });
          } else if (state.status == CreateOrderStatus.failure) {
            // 409 ACTIVE_ORDER_EXISTS → distinct dialog with deep-link.
            if (state.errorCode == 'ACTIVE_ORDER_EXISTS') {
              await _showActiveOrderDialog(context);
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? 'Failed to create order.'),
              ),
            );
          }
        },
        builder: (context, createState) {
          return BlocBuilder<RoutesCubit, RoutesState>(
            builder: (context, routesState) {
              if (routesState.status == RoutesStatus.loaded) {
                _onRouteResolved(routesState.routes);
              }
              final routeOk = routesState.status == RoutesStatus.loaded &&
                  routesState.routes.isNotEmpty;
              final routeEmpty = routesState.status == RoutesStatus.empty;
              final routeLoading =
                  routesState.status == RoutesStatus.loading ||
                      routesState.status == RoutesStatus.initial;
              final routeFailed =
                  routesState.status == RoutesStatus.failure;
              return BlocBuilder<GeoCubit, GeoState>(
                bloc: sl<GeoCubit>(),
                builder: (context, _) => BlocBuilder<OrderDraftCubit, OrderDraft>(
                  builder: (context, draft) {
                  final basePrice = draft.basePrice ?? 0;
                  final minP =
                      (basePrice * 0.3).round().clamp(1000, 1 << 31);
                  final maxP = basePrice <= 0
                      ? 1000000
                      : (basePrice * 5).round().clamp(minP + _formatStep, 1 << 31);
                  final current = (draft.passengerPrice ?? basePrice)
                      .clamp(minP, maxP);
                  final submitting =
                      createState.status == CreateOrderStatus.submitting;
                  final canSubmit = routeOk &&
                      draft.canCreateOrder &&
                      current >= minP &&
                      current <= maxP &&
                      !submitting;

                  // Route'siz holatda erkin narx: kamida 1 000 so'm, max 100M.
                  // Controller'da matn "10 000" formatda saqlanadi, parse'da
                  // bo'sh joylarni olib tashlaymiz.
                  final freePrice = int.tryParse(
                          _freePriceCtrl.text.replaceAll(RegExp(r'\s+'), '')) ??
                      0;
                  final canSubmitFree = routeEmpty &&
                      draft.fromRegionId != null &&
                      draft.toRegionId != null &&
                      freePrice >= 1000 &&
                      freePrice <= 100000000 &&
                      !submitting;
                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding:
                              const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _MapPreview(
                                controller: _mapController,
                                pickup: _pickupPoint(draft),
                                dropoff: _dropoffPoint(draft),
                                pickupExact: draft.pickup != null,
                                dropoffExact: draft.dropoff != null,
                                polyline: _polyline,
                                loading: _loadingRoutePolyline,
                              ),
                              const SizedBox(height: 14),
                              _RouteHeader(draft: draft),
                              const SizedBox(height: 14),
                              if (routeLoading)
                                const _Loading(text: 'Looking up route…')
                              else if (routeFailed)
                                _RetryBanner(
                                  onRetry: () => context
                                      .read<RoutesCubit>()
                                      .load(
                                        fromRegionId: draft.fromRegionId!,
                                        toRegionId: draft.toRegionId!,
                                      ),
                                )
                              else if (routeEmpty) ...[
                                _FreePriceIntro(
                                  // Stack'ni tozalab Home → O1 qilamiz —
                                  // shunda O1'dan back home'ga qaytadi
                                  // (ilovadan chiqib ketmaydi).
                                  onChange: () {
                                    context.go(RouteNames.home);
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      if (!context.mounted) return;
                                      context.push(RouteNames.createOrder);
                                    });
                                  },
                                ),
                                const SizedBox(height: 14),
                                _FreePriceField(
                                  controller: _freePriceCtrl,
                                  onChanged: (_) => setState(() {}),
                                  formatPrice: _formatPrice,
                                ),
                                const SizedBox(height: 14),
                                _ScheduledAtField(
                                  value: draft.scheduledAt,
                                  label:
                                      _formatScheduledAt(draft.scheduledAt),
                                  onPick: () => _pickScheduledAt(
                                    context,
                                    draft.scheduledAt,
                                  ),
                                  onClear: draft.scheduledAt == null
                                      ? null
                                      : () => context
                                          .read<OrderDraftCubit>()
                                          .setScheduledAt(null),
                                ),
                                const SizedBox(height: 14),
                                _SeatsRow(
                                  seats: draft.seatsRequested,
                                  onChanged: (v) => context
                                      .read<OrderDraftCubit>()
                                      .setSeats(v),
                                ),
                                const SizedBox(height: 14),
                                _RideTypeRow(
                                  selected: draft.rideType,
                                  onChanged: (t) => context
                                      .read<OrderDraftCubit>()
                                      .setRideType(t),
                                ),
                              ]
                              else if (routeOk) ...[
                                _RouteFacts(draft: draft),
                                const SizedBox(height: 14),
                                _PriceSection(
                                  basePrice: basePrice,
                                  price: current,
                                  min: minP,
                                  max: maxP,
                                  onChanged: (v) {
                                    final stepped =
                                        (v / _formatStep).round() *
                                            _formatStep;
                                    context
                                        .read<OrderDraftCubit>()
                                        .setPrice(stepped.clamp(minP, maxP));
                                  },
                                  formatPrice: _formatPrice,
                                ),
                                const SizedBox(height: 14),
                                _ScheduledAtField(
                                  value: draft.scheduledAt,
                                  label:
                                      _formatScheduledAt(draft.scheduledAt),
                                  onPick: () => _pickScheduledAt(
                                    context,
                                    draft.scheduledAt,
                                  ),
                                  onClear: draft.scheduledAt == null
                                      ? null
                                      : () => context
                                          .read<OrderDraftCubit>()
                                          .setScheduledAt(null),
                                ),
                                const SizedBox(height: 14),
                                _SeatsRow(
                                  seats: draft.seatsRequested,
                                  onChanged: (v) => context
                                      .read<OrderDraftCubit>()
                                      .setSeats(v),
                                ),
                                const SizedBox(height: 14),
                                _RideTypeRow(
                                  selected: draft.rideType,
                                  onChanged: (t) => context
                                      .read<OrderDraftCubit>()
                                      .setRideType(t),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                          child: SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: routeEmpty
                                  ? (canSubmitFree
                                      ? () {
                                          // Erkin narxni draftga yozib submit.
                                          context
                                              .read<OrderDraftCubit>()
                                              .setPrice(freePrice);
                                          final freshDraft = sl<OrderDraftCubit>().state;
                                          context
                                              .read<CreateOrderCubit>()
                                              .submit(freshDraft);
                                        }
                                      : null)
                                  : (canSubmit
                                      ? () => context
                                          .read<CreateOrderCubit>()
                                          .submit(draft)
                                      : null),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                                disabledBackgroundColor:
                                    AppColors.lightGrey,
                                disabledForegroundColor: AppColors.grey,
                              ),
                              child: submitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.onPrimary,
                                      ),
                                    )
                                  : const Text(
                                      'Place order',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MapPreview extends StatelessWidget {
  const _MapPreview({
    required this.controller,
    required this.pickup,
    required this.dropoff,
    required this.pickupExact,
    required this.dropoffExact,
    required this.polyline,
    required this.loading,
  });

  final MapController controller;
  final LatLng? pickup;
  final LatLng? dropoff;
  final bool pickupExact;
  final bool dropoffExact;
  final List<LatLng> polyline;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final hasBoth = pickup != null && dropoff != null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 200,
        child: Stack(
          children: [
            if (hasBoth)
              FlutterMap(
                mapController: controller,
                options: MapOptions(
                  initialCenter: pickup!,
                  initialZoom: 9,
                  minZoom: 5,
                  maxZoom: 18,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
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
                  if (polyline.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: polyline,
                          color: Colors.white,
                          strokeWidth: 9,
                        ),
                        Polyline(
                          points: polyline,
                          color: AppColors.black,
                          strokeWidth: 5,
                        ),
                        Polyline(
                          points: polyline,
                          color: AppColors.primary,
                          strokeWidth: 3,
                        ),
                      ],
                    )
                  else
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [pickup!, dropoff!],
                          color: AppColors.black,
                          strokeWidth: 3,
                          pattern:
                              StrokePattern.dashed(segments: const [6, 4]),
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: pickup!,
                        width: 28,
                        height: 28,
                        child: _MarkerDot(
                          color: AppColors.success,
                          exact: pickupExact,
                        ),
                      ),
                      Marker(
                        point: dropoff!,
                        width: 28,
                        height: 28,
                        child: _MarkerDot(
                          color: AppColors.error,
                          exact: dropoffExact,
                        ),
                      ),
                    ],
                  ),
                ],
              )
            else
              Container(
                color: AppColors.surface,
                alignment: Alignment.center,
                child: const Text(
                  'No location data yet',
                  style: TextStyle(fontSize: 12, color: AppColors.grey),
                ),
              ),
            if (loading)
              const Positioned(
                top: 10,
                right: 10,
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.black,
                  ),
                ),
              ),
            // Hint when at least one endpoint is region-only (no exact pin).
            if (hasBoth && (!pickupExact || !dropoffExact))
              Positioned(
                left: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Approximate (region center)',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MarkerDot extends StatelessWidget {
  const _MarkerDot({required this.color, required this.exact});
  final Color color;
  final bool exact;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: exact ? color : color.withValues(alpha: 0.6),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white,
          width: 3,
        ),
      ),
    );
  }
}

class _RouteHeader extends StatelessWidget {
  const _RouteHeader({required this.draft});
  final OrderDraft draft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(
            color: AppColors.success,
            icon: PhosphorIconsFill.circle,
            label: 'From',
            value: draft.pickupAddress ?? draft.fromRegionName ?? '—',
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
            child:
                Container(width: 2, height: 16, color: AppColors.lightGrey),
          ),
          _line(
            color: AppColors.error,
            icon: PhosphorIconsFill.mapPin,
            label: 'To',
            value: draft.dropoffAddress ?? draft.toRegionName ?? '—',
          ),
        ],
      ),
    );
  }

  Widget _line({
    required Color color,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Icon(icon, size: 12, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RouteFacts extends StatelessWidget {
  const _RouteFacts({required this.draft});
  final OrderDraft draft;

  @override
  Widget build(BuildContext context) {
    final km = draft.distanceKm;
    final min = draft.estimatedDurationMin;
    if (km == null && min == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (km != null) ...[
            Icon(PhosphorIconsRegular.path, size: 14, color: AppColors.charcoal),
            const SizedBox(width: 6),
            Text(
              '${km.round()} km',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            const SizedBox(width: 16),
          ],
          if (min != null) ...[
            Icon(PhosphorIconsRegular.clock, size: 14, color: AppColors.charcoal),
            const SizedBox(width: 6),
            Text(
              '~$min min',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceSection extends StatelessWidget {
  const _PriceSection({
    required this.basePrice,
    required this.price,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.formatPrice,
  });

  final int basePrice;
  final int price;
  final int min;
  final int max;
  final ValueChanged<double> onChanged;
  final String Function(int) formatPrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Your offer',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.grey,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              if (basePrice > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'rec. ${formatPrice(basePrice)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.charcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatPrice(price),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: AppColors.black,
                    height: 1,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 8),
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    "so'm",
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.charcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.black,
              inactiveTrackColor: AppColors.lightGrey,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.18),
              trackHeight: 4,
            ),
            child: Slider(
              value: price.toDouble().clamp(min.toDouble(), max.toDouble()),
              min: min.toDouble(),
              max: max.toDouble(),
              // 1000-som steps per ORDER_CREATION_FLOW §6.3.
              divisions: ((max - min) / 1000).round().clamp(1, 1000),
              label: '${(price / 1000).round()} k',
              onChanged: onChanged,
            ),
          ),
          Row(
            children: [
              Text(
                '${formatPrice(min)} so\'m',
                style: const TextStyle(fontSize: 11, color: AppColors.grey),
              ),
              const Spacer(),
              Text(
                '${formatPrice(max)} so\'m',
                style: const TextStyle(fontSize: 11, color: AppColors.grey),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Drivers see this and can accept or counter-offer.',
            style: TextStyle(fontSize: 11, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

class _SeatsRow extends StatelessWidget {
  const _SeatsRow({required this.seats, required this.onChanged});
  final int seats;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Row(
        children: [
          Icon(PhosphorIconsRegular.userCircle,
              size: 18, color: AppColors.black),
          const SizedBox(width: 10),
          const Text(
            'Seats',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
          const Spacer(),
          _RoundBtn(
            icon: PhosphorIconsRegular.minus,
            onTap: seats > 1 ? () => onChanged(seats - 1) : null,
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$seats',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.black,
              ),
            ),
          ),
          _RoundBtn(
            icon: PhosphorIconsRegular.plus,
            onTap: seats < 4 ? () => onChanged(seats + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _RideTypeRow extends StatelessWidget {
  const _RideTypeRow({required this.selected, required this.onChanged});
  final RideType selected;
  final ValueChanged<RideType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _opt(RideType.solo, 'Solo', PhosphorIconsRegular.user),
          _opt(RideType.shared, 'Shared', PhosphorIconsRegular.users),
        ],
      ),
    );
  }

  Widget _opt(RideType t, String label, IconData icon) {
    final active = t == selected;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: () => onChanged(t),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? AppColors.black : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: active ? Colors.white : AppColors.charcoal,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AppColors.charcoal,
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

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled ? AppColors.surface : AppColors.background,
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Icon(
            icon,
            size: 14,
            color: enabled ? AppColors.black : AppColors.grey,
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.black,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppColors.charcoal),
          ),
        ],
      ),
    );
  }
}

class _FreePriceIntro extends StatelessWidget {
  const _FreePriceIntro({required this.onChange});
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIconsFill.tag,
                  size: 16,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Set your own price',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            "There's no published price for this destination yet. Enter the amount "
            "you're willing to pay and drivers will see your order.",
            style: TextStyle(
              fontSize: 12,
              color: AppColors.charcoal,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onChange,
            icon: Icon(
              PhosphorIconsRegular.arrowsCounterClockwise,
              size: 14,
              color: AppColors.black,
            ),
            label: const Text(
              'Or change destination',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 28),
              alignment: Alignment.centerLeft,
            ),
          ),
        ],
      ),
    );
  }
}

class _FreePriceField extends StatelessWidget {
  const _FreePriceField({
    required this.controller,
    required this.onChanged,
    required this.formatPrice,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String Function(int) formatPrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your price',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.grey,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // IntrinsicWidth + min width → TextField raqamga yopishadi va
                // "so'm" o'ng tomonda zich turadi.
                IntrinsicWidth(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 100),
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      cursorColor: AppColors.black,
                      textAlign: TextAlign.right,
                      onChanged: onChanged,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: AppColors.black,
                        height: 1,
                        letterSpacing: -0.5,
                      ),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: formatPrice(50000),
                        hintStyle: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: AppColors.lightGrey,
                          height: 1,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text(
                    "so'm",
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.charcoal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in const [50000, 100000, 150000, 200000, 300000])
                _PricePresetChip(
                  label: formatPrice(preset),
                  onTap: () {
                    final formatted = formatPrice(preset);
                    controller.text = formatted;
                    controller.selection = TextSelection.fromPosition(
                      TextPosition(offset: formatted.length),
                    );
                    onChanged(formatted);
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "Min 1 000 · max 100 000 000 so'm. Drivers see this and decide whether to take the trip.",
            style: TextStyle(fontSize: 11, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

class _PricePresetChip extends StatelessWidget {
  const _PricePresetChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduledAtField extends StatelessWidget {
  const _ScheduledAtField({
    required this.value,
    required this.label,
    required this.onPick,
    this.onClear,
  });

  final DateTime? value;
  final String label;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final has = value != null;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                child: Icon(
                  PhosphorIconsRegular.calendar,
                  size: 18,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Departure',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: has ? AppColors.black : AppColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
              if (has && onClear != null)
                IconButton(
                  onPressed: onClear,
                  icon: Icon(
                    PhosphorIconsRegular.x,
                    size: 16,
                    color: AppColors.grey,
                  ),
                  tooltip: 'Clear (use Now)',
                  visualDensity: VisualDensity.compact,
                )
              else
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


class _RetryBanner extends StatelessWidget {
  const _RetryBanner({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Row(
        children: [
          Icon(PhosphorIconsRegular.warning,
              size: 18, color: AppColors.error),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              "Couldn't load route.",
              style: TextStyle(fontSize: 13, color: AppColors.charcoal),
            ),
          ),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

/// Foydalanuvchi yozayotgan paytda raqamlarni "10 000" formatga keltiradi.
/// Faqat raqam belgilarini qabul qiladi (boshqa filter alohida ulanadi).
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\s+'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    // Raqam emas — eski qiymatni qaytaramiz (qo'shimcha himoya).
    if (!RegExp(r'^\d+$').hasMatch(digits)) return oldValue;

    final formatted = _withSeparators(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static String _withSeparators(String digits) {
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      buf.write(digits[i]);
      final left = digits.length - i - 1;
      if (left > 0 && left % 3 == 0) buf.write(' ');
    }
    return buf.toString();
  }
}
