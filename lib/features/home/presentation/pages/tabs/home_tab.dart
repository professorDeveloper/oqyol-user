import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/routing/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../geo/domain/entities/district.dart';
import '../../../../geo/domain/entities/region.dart';
import '../../../../geo/presentation/bloc/geo_cubit.dart';
import '../../../../geo/presentation/widgets/district_picker_sheet.dart';
import '../../../../geo/presentation/widgets/region_picker_sheet.dart';
import '../../../../home_address/data/saved_places_storage.dart';
import '../../../../home_address/domain/entities/home_address.dart';
import '../../../../home_address/presentation/bloc/saved_places_cubit.dart';
import '../../../../map/presentation/pages/map_pick_page.dart';
import '../../../../orders/domain/entities/order.dart';
import '../../../../orders/presentation/bloc/my_orders_cubit.dart';
import '../../../../orders/presentation/bloc/order_draft_cubit.dart';
import '../../../../profile/presentation/bloc/profile_cubit.dart';
import '../../widgets/home_shell_scope.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with WidgetsBindingObserver {
  static const Duration _activePollInterval = Duration(seconds: 30);
  // Inbox tab index in the shell (Home=0, Orders=1, Inbox=2, Profile=3).
  static const int _inboxTabIndex = 2;

  Region? _fromRegion;
  District? _fromDistrict;
  Region? _toRegion;
  LatLng? _pinA;
  LatLng? _pinB;
  String? _pinAddressA;
  String? _pinAddressB;

  OrderDraftCubit get _draft => sl<OrderDraftCubit>();
  GeoCubit get _geo => sl<GeoCubit>();
  SavedPlacesCubit get _saved => sl<SavedPlacesCubit>();
  late final MyOrdersCubit _activeOrdersCubit;
  late final MyOrdersCubit _recentOrdersCubit;

  Timer? _activePollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeOrdersCubit = sl<MyOrdersCubit>();
    _recentOrdersCubit = sl<MyOrdersCubit>();
    _activeOrdersCubit.load(
      statusFilter: const ['OPEN', 'ACCEPTED', 'ARRIVED'],
    );
    _recentOrdersCubit.load(
      statusFilter: const ['FOUND', 'CANCELLED', 'EXPIRED'],
    );
    _startActivePolling();
    _geo.loadRegions();

    final initial = _draft.state;
    if (initial.fromRegionId != null) {
      _fromRegion = Region(
        id: initial.fromRegionId!,
        name: initial.fromRegionName ?? '',
      );
    }
    if (initial.fromDistrictId != null) {
      _fromDistrict = District(
        id: initial.fromDistrictId!,
        regionId: initial.fromRegionId ?? '',
        name: initial.fromDistrictName ?? '',
      );
    }
    if (initial.toRegionId != null) {
      _toRegion = Region(
        id: initial.toRegionId!,
        name: initial.toRegionName ?? '',
      );
    }
    _pinA = initial.pickup;
    _pinAddressA = initial.pickupAddress;
    _pinB = initial.dropoff;
    _pinAddressB = initial.dropoffAddress;
  }

  // --------------------- pickers ---------------------
  Future<void> _pickFromRegion(StateSetter? sheetSetState) async {
    final picked = await showRegionPickerSheet(
      context,
      selectedId: _fromRegion?.id,
    );
    if (picked == null) return;
    switch (picked) {
      case RegionPicked(:final region):
        final changed = region.id != _fromRegion?.id;
        if (changed) {
          // Picking a region cancels any stale map pin for FROM. Otherwise the
          // displayed address would still reflect the previous map pin.
          _fromRegion = region;
          _fromDistrict = null;
          _pinA = null;
          _pinAddressA = null;
          _draft.setFromRegion(id: region.id, name: region.name);
          _draft.clearPickup();
          setState(() {});
          sheetSetState?.call(() {});
        }
        if (!mounted) return;
        final district = await showDistrictPickerSheet(
          context,
          regionId: region.id,
          selectedId: _fromDistrict?.id,
        );
        if (district != null) {
          _fromDistrict = district;
          _draft.setFromDistrict(id: district.id, name: district.name);
          setState(() {});
          sheetSetState?.call(() {});
        }
      case MapPickRequested():
        await _openMap();
        sheetSetState?.call(() {});
    }
  }

  Future<void> _pickFromDistrict(StateSetter? sheetSetState) async {
    final region = _fromRegion;
    if (region == null) return;
    final picked = await showDistrictPickerSheet(
      context,
      regionId: region.id,
      selectedId: _fromDistrict?.id,
    );
    if (picked != null) {
      _fromDistrict = picked;
      _draft.setFromDistrict(id: picked.id, name: picked.name);
      setState(() {});
      sheetSetState?.call(() {});
    }
  }

  Future<void> _pickToRegion(StateSetter? sheetSetState) async {
    final picked = await showRegionPickerSheet(
      context,
      selectedId: _toRegion?.id,
    );
    if (picked == null) return;
    switch (picked) {
      case RegionPicked(:final region):
        final changed = region.id != _toRegion?.id;
        if (changed) {
          _toRegion = region;
          _pinB = null;
          _pinAddressB = null;
          _draft.setToRegion(id: region.id, name: region.name);
          _draft.clearDropoff();
          setState(() {});
          sheetSetState?.call(() {});
        }
      case MapPickRequested():
        await _openMap();
        sheetSetState?.call(() {});
    }
  }

  Future<void> _openMap() async {
    if (!mounted) return;
    final result = await context.push<MapPickResult>(
      RouteNames.mapPick,
      extra: MapPickArgs(
        initialA: _pinA,
        initialB: _pinB,
        initialAddressA: _pinAddressA,
        initialAddressB: _pinAddressB,
      ),
    );
    if (result != null) {
      _pinA = result.a;
      _pinB = result.b;
      _pinAddressA = result.addressA;
      _pinAddressB = result.addressB;
      _draft.setPickup(result.a, result.addressA);
      _draft.setDropoff(result.b, result.addressB);
      _tryDeriveRegions();
      setState(() {});
    }
  }

  void _tryDeriveRegions() {
    final regions = _geo.state.regions;
    if (regions.isEmpty) return;
    String coreFn(String s) => s
        .toLowerCase()
        .replaceAll('viloyati', '')
        .replaceAll('shahri', '')
        .replaceAll('tumani', '')
        .replaceAll('respublikasi', '')
        .replaceAll(RegExp(r"[`'’]"), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    Region? match(String? address) {
      if (address == null || address.isEmpty) return null;
      final a = coreFn(address);
      if (a.isEmpty) return null;
      final sorted = [...regions]
        ..sort((x, y) => coreFn(y.name).length.compareTo(coreFn(x.name).length));
      for (final r in sorted) {
        final core = coreFn(r.name);
        if (core.isEmpty) continue;
        if (a.contains(core)) return r;
      }
      return null;
    }

    if (_fromRegion == null) {
      final r = match(_pinAddressA);
      if (r != null) {
        _fromRegion = r;
        _draft.setFromRegion(id: r.id, name: r.name);
      }
    }
    if (_toRegion == null) {
      final r = match(_pinAddressB);
      if (r != null) {
        _toRegion = r;
        _draft.setToRegion(id: r.id, name: r.name);
      }
    }
  }

  void _swapAB() {
    final tmpRegion = _fromRegion;
    _fromRegion = _toRegion;
    _toRegion = tmpRegion;
    _fromDistrict = null;
    final tmpPin = _pinA;
    final tmpAddr = _pinAddressA;
    _pinA = _pinB;
    _pinAddressA = _pinAddressB;
    _pinB = tmpPin;
    _pinAddressB = tmpAddr;
    if (_fromRegion != null) {
      _draft.setFromRegion(id: _fromRegion!.id, name: _fromRegion!.name);
    }
    if (_toRegion != null) {
      _draft.setToRegion(id: _toRegion!.id, name: _toRegion!.name);
    }
    _draft.setFromDistrict();
    _draft.setPickup(_pinA, _pinAddressA);
    _draft.setDropoff(_pinB, _pinAddressB);
    setState(() {});
  }

  void _clearAll() {
    _fromRegion = null;
    _fromDistrict = null;
    _toRegion = null;
    _pinA = null;
    _pinB = null;
    _pinAddressA = null;
    _pinAddressB = null;
    _draft.reset();
    setState(() {});
  }

  void _continue() {
    if (_fromRegion == null || _toRegion == null) {
      HapticFeedback.selectionClick();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('home_pick_error'.tr()),
          duration: const Duration(milliseconds: 1800),
        ),
      );
      return;
    }
    if (_fromRegion!.id == _toRegion!.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('home_same_region_error'.tr()),
          duration: const Duration(milliseconds: 2200),
        ),
      );
      return;
    }
    context.push(RouteNames.createOrderConfirm);
  }

  Future<void> _openWhereToSheet() async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => _WhereToSheet(
        getFromRegion: () => _fromRegion,
        getFromDistrict: () => _fromDistrict,
        getToRegion: () => _toRegion,
        getPinAddressA: () => _pinAddressA,
        getPinAddressB: () => _pinAddressB,
        onPickFrom: (s) => _pickFromRegion(s),
        onPickFromDistrict: (s) => _pickFromDistrict(s),
        onPickTo: (s) => _pickToRegion(s),
        onPickOnMap: () async {
          Navigator.of(ctx).pop();
          await _openMap();
        },
        onSwap: _swapAB,
        onClearAll: _clearAll,
        onContinue: () {
          if (_fromRegion != null &&
              _toRegion != null &&
              _fromRegion!.id != _toRegion!.id) {
            Navigator.of(ctx).pop();
            _continue();
          } else {
            _continue();
          }
        },
      ),
    );
    if (mounted) setState(() {});
  }

  // --------------------- saved places ---------------------
  Future<void> _onSavedPlaceTapped(SavedPlaceSlot slot, String label) async {
    final saved = _saved.get(slot);
    if (saved != null) {
      // One-tap: set as destination + open confirm.
      _pinB = saved.point;
      _pinAddressB = saved.address;
      _draft.setDropoff(saved.point, saved.address);
      if (saved.regionId != null && saved.regionName != null) {
        _toRegion = Region(id: saved.regionId!, name: saved.regionName!);
        _draft.setToRegion(id: saved.regionId!, name: saved.regionName!);
      } else {
        _tryDeriveRegions();
      }
      setState(() {});
      if (_fromRegion != null &&
          _toRegion != null &&
          _fromRegion!.id != _toRegion!.id) {
        _continue();
      } else {
        await _openWhereToSheet();
      }
      return;
    }
    // Empty slot — prompt to pick on map.
    await _showSavePlaceSheet(slot, label);
  }

  Future<void> _onSavedPlaceLongPressed(
    SavedPlaceSlot slot,
    String label,
  ) async {
    final saved = _saved.get(slot);
    if (saved == null) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SavedPlaceMenu(
        label: label,
        address: saved.address,
        onChange: () async {
          Navigator.of(ctx).pop();
          await _showSavePlaceSheet(slot, label);
        },
        onRemove: () async {
          Navigator.of(ctx).pop();
          await _saved.clear(slot);
          if (mounted) setState(() {});
        },
      ),
    );
  }

  Future<void> _showSavePlaceSheet(SavedPlaceSlot slot, String label) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SavePlacePromptSheet(
        label: label,
        onPickOnMap: () async {
          Navigator.of(ctx).pop();
          final result = await context.push<MapPickResult>(
            RouteNames.mapPick,
            extra: MapPickArgs(
              initialA: _pinA,
              initialB: _pinB,
              initialAddressA: _pinAddressA,
              initialAddressB: _pinAddressB,
            ),
          );
          if (result != null) {
            final addr = HomeAddress(
              point: result.b,
              address: result.addressB ?? '',
            );
            await _saved.save(slot, addr);
            if (mounted) setState(() {});
          }
        },
      ),
    );
  }

  // --------------------- polling lifecycle ---------------------
  Future<void> _refresh() async {
    await Future.wait([
      _activeOrdersCubit.load(
        statusFilter: const ['OPEN', 'ACCEPTED', 'ARRIVED'],
      ),
      _recentOrdersCubit.load(
        statusFilter: const ['FOUND', 'CANCELLED', 'EXPIRED'],
      ),
      _geo.loadRegions(force: true),
    ]);
  }

  void _startActivePolling() {
    _activePollTimer?.cancel();
    _activePollTimer = Timer.periodic(_activePollInterval, (_) {
      if (!mounted) return;
      _activeOrdersCubit.load(
        statusFilter: const ['OPEN', 'ACCEPTED', 'ARRIVED'],
      );
    });
  }

  void _stopActivePolling() {
    _activePollTimer?.cancel();
    _activePollTimer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _activeOrdersCubit.load(
        statusFilter: const ['OPEN', 'ACCEPTED', 'ARRIVED'],
      );
      _startActivePolling();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _stopActivePolling();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopActivePolling();
    super.dispose();
  }

  // --------------------- build ---------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: Colors.white,
          onRefresh: _refresh,
          child: BlocProvider.value(
            value: _activeOrdersCubit,
            child: BlocBuilder<MyOrdersCubit, MyOrdersState>(
              builder: (context, ordersState) {
                final activeOrder = ordersState.orders.isNotEmpty
                    ? ordersState.orders.first
                    : null;
                return CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _HeaderBar(
                        onNotificationsTap: () {
                          HomeShellScope.of(context)
                              .switchToTab(_inboxTabIndex);
                        },
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (activeOrder != null) ...[
                              _ActiveTripCard(
                                order: activeOrder,
                                onTap: () => context.push(
                                  RouteNames.orderDetail(activeOrder.id),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            _WhereToBar(
                              hasSelection:
                                  _fromRegion != null || _toRegion != null,
                              onTap: _openWhereToSheet,
                            ),
                            const SizedBox(height: 14),
                            BlocProvider.value(
                              value: _saved,
                              child: BlocBuilder<SavedPlacesCubit,
                                  Map<SavedPlaceSlot, HomeAddress>>(
                                builder: (context, saved) {
                                  return _SavedPlacesRow(
                                    saved: saved,
                                    onTap: _onSavedPlaceTapped,
                                    onLongPress: _onSavedPlaceLongPressed,
                                    onAdd: () async {
                                      // Tap "Add" — let user choose which slot
                                      // is empty and store an address.
                                      await _showAddSlotChooser();
                                    },
                                  );
                                },
                              ),
                            ),
                            if (_fromRegion != null || _toRegion != null) ...[
                              const SizedBox(height: 18),
                              _RouteSummaryCard(
                                fromLabel: _displayFrom(),
                                toLabel: _displayTo(),
                                onEdit: _openWhereToSheet,
                                onSwap: _swapAB,
                              ),
                              const SizedBox(height: 12),
                              _ContinueButton(
                                enabled: _fromRegion != null &&
                                    _toRegion != null &&
                                    _fromRegion!.id != _toRegion!.id,
                                onTap: _continue,
                              ),
                            ],
                            const SizedBox(height: 28),
                            BlocProvider.value(
                              value: _recentOrdersCubit,
                              child: BlocBuilder<MyOrdersCubit, MyOrdersState>(
                                builder: (context, recentState) =>
                                    _RecentTrips(orders: recentState.orders),
                              ),
                            ),
                            const SizedBox(height: 140),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddSlotChooser() async {
    final available = SavedPlaceSlot.values
        .where((s) => _saved.get(s) == null)
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('home_saved_remove'.tr())),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _SlotChooserSheet(
          slots: available,
          labels: _slotLabels(),
          onPick: (slot) async {
            Navigator.of(ctx).pop();
            await _showSavePlaceSheet(slot, _slotLabels()[slot]!);
          },
        );
      },
    );
  }

  Map<SavedPlaceSlot, String> _slotLabels() => {
        SavedPlaceSlot.home: 'home_saved_home'.tr(),
        SavedPlaceSlot.work: 'home_saved_work'.tr(),
        SavedPlaceSlot.airport: 'home_saved_airport'.tr(),
      };

  String _displayFrom() {
    if (_pinAddressA != null && _pinAddressA!.isNotEmpty) return _pinAddressA!;
    final r = _fromRegion?.name ?? '—';
    final d = _fromDistrict?.name;
    return d != null && d.isNotEmpty ? '$r · $d' : r;
  }

  String _displayTo() {
    if (_pinAddressB != null && _pinAddressB!.isNotEmpty) return _pinAddressB!;
    return _toRegion?.name ?? '—';
  }
}

// ============================================================
// Header — avatar + greeting + bell.
// ============================================================
class _HeaderBar extends StatelessWidget {
  const _HeaderBar({required this.onNotificationsTap});

  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          final first = state.user?.firstName ?? '';
          final last = state.user?.lastName ?? '';
          final avatarUrl = state.user?.avatarUrl;
          final greeting = first.isEmpty
              ? 'tab_home'.tr()
              : 'home_welcome'.tr(namedArgs: {'name': first});
          return Row(
            children: [
              _Avatar(
                first: first,
                last: last,
                avatarUrl: avatarUrl,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _timeOfDayKey(),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.grey,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        color: AppColors.black,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              _CircleIconButton(
                icon: PhosphorIconsRegular.bellSimple,
                onTap: onNotificationsTap,
              ),
            ],
          );
        },
      ),
    );
  }

  String _timeOfDayKey() {
    final h = DateTime.now().hour;
    if (h < 5) return 'home_greeting_night'.tr();
    if (h < 12) return 'home_greeting_morning'.tr();
    if (h < 17) return 'home_greeting_afternoon'.tr();
    if (h < 21) return 'home_greeting_evening'.tr();
    return 'home_greeting_night'.tr();
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.first,
    required this.last,
    required this.avatarUrl,
  });
  final String first;
  final String last;
  final String? avatarUrl;

  String _initials() {
    final f = first.trim();
    final l = last.trim();
    if (f.isEmpty && l.isEmpty) return '·';
    final a = f.isNotEmpty ? f[0] : '';
    final b = l.isNotEmpty ? l[0] : '';
    return (a + b).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = avatarUrl != null && avatarUrl!.isNotEmpty;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withValues(alpha: 0.18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
          width: 1,
        ),
        image: hasImage
            ? DecorationImage(
                image: NetworkImage(avatarUrl!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: hasImage
          ? null
          : Text(
              _initials(),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.black,
                letterSpacing: 0.3,
              ),
            ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Icon(icon, size: 18, color: AppColors.black),
        ),
      ),
    );
  }
}

// ============================================================
// Where-to bar — primary CTA.
// ============================================================
class _WhereToBar extends StatelessWidget {
  const _WhereToBar({required this.hasSelection, required this.onTap});

  final bool hasSelection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.lightGrey),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.lightGrey),
                ),
                child: Icon(
                  PhosphorIconsBold.magnifyingGlass,
                  size: 16,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  hasSelection
                      ? 'home_change_route'.tr()
                      : 'home_where_to_short'.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.black,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Icon(
                PhosphorIconsRegular.arrowRight,
                size: 18,
                color: AppColors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Saved-places shortcuts row.
// ============================================================
class _SavedPlacesRow extends StatelessWidget {
  const _SavedPlacesRow({
    required this.saved,
    required this.onTap,
    required this.onLongPress,
    required this.onAdd,
  });

  final Map<SavedPlaceSlot, HomeAddress> saved;
  final Future<void> Function(SavedPlaceSlot, String) onTap;
  final Future<void> Function(SavedPlaceSlot, String) onLongPress;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final entries = <_SavedEntry>[
      _SavedEntry(
        slot: SavedPlaceSlot.home,
        icon: PhosphorIconsFill.house,
        label: 'home_saved_home'.tr(),
      ),
      _SavedEntry(
        slot: SavedPlaceSlot.work,
        icon: PhosphorIconsFill.briefcase,
        label: 'home_saved_work'.tr(),
      ),
      _SavedEntry(
        slot: SavedPlaceSlot.airport,
        icon: PhosphorIconsFill.airplaneTilt,
        label: 'home_saved_airport'.tr(),
      ),
    ];
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          for (final e in entries) ...[
            _SavedPlaceChip(
              icon: e.icon,
              label: e.label,
              hasSaved: saved.containsKey(e.slot),
              subtitle: saved[e.slot]?.address,
              onTap: () => onTap(e.slot, e.label),
              onLongPress: () => onLongPress(e.slot, e.label),
            ),
            const SizedBox(width: 10),
          ],
          _SavedPlaceChip(
            icon: PhosphorIconsRegular.plus,
            label: 'home_saved_add'.tr(),
            hasSaved: false,
            dashed: true,
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}

class _SavedEntry {
  _SavedEntry({required this.slot, required this.icon, required this.label});
  final SavedPlaceSlot slot;
  final IconData icon;
  final String label;
}

class _SavedPlaceChip extends StatelessWidget {
  const _SavedPlaceChip({
    required this.icon,
    required this.label,
    required this.hasSaved,
    required this.onTap,
    this.subtitle,
    this.onLongPress,
    this.dashed = false,
  });

  final IconData icon;
  final String label;
  final bool hasSaved;
  final String? subtitle;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 110,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: dashed
                      ? AppColors.surface
                      : hasSaved
                          ? AppColors.black
                          : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color:
                        hasSaved ? AppColors.black : AppColors.lightGrey,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 13,
                  color: hasSaved ? Colors.white : AppColors.black,
                ),
              ),
              const SizedBox(height: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.black,
                    height: 1.1,
                  ),
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 1),
                Flexible(
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.grey,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Route summary — visible after From/To picked.
// ============================================================
class _RouteSummaryCard extends StatelessWidget {
  const _RouteSummaryCard({
    required this.fromLabel,
    required this.toLabel,
    required this.onEdit,
    required this.onSwap,
  });

  final String fromLabel;
  final String toLabel;
  final VoidCallback onEdit;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 2,
                    height: 22,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: AppColors.lightGrey,
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fromLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    toLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MiniIconButton(
                  icon: PhosphorIconsRegular.arrowsDownUp,
                  onTap: onSwap,
                ),
                const SizedBox(height: 6),
                _MiniIconButton(
                  icon: PhosphorIconsRegular.pencilSimple,
                  onTap: onEdit,
                ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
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
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Icon(icon, size: 14, color: AppColors.black),
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: enabled ? onTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.black,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.lightGrey,
          disabledForegroundColor: AppColors.grey,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'home_continue_cta'.tr(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              PhosphorIconsBold.arrowRight,
              size: 16,
              color: enabled ? AppColors.primary : AppColors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Active trip card — light style, primary accent strip.
// ============================================================
class _ActiveTripCard extends StatelessWidget {
  const _ActiveTripCard({required this.order, required this.onTap});

  final TripOrder order;
  final VoidCallback onTap;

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

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (order.status) {
      OrderStatus.open => 'home_active_searching'.tr(),
      OrderStatus.accepted => 'home_active_driver_coming'.tr(),
      OrderStatus.arrived => 'home_active_driver_arrived'.tr(),
      OrderStatus.found => 'home_active_on_trip'.tr(),
      _ => 'home_active_default'.tr(),
    };
    final statusIcon = switch (order.status) {
      OrderStatus.open => PhosphorIconsFill.broadcast,
      OrderStatus.accepted => PhosphorIconsFill.car,
      OrderStatus.arrived => PhosphorIconsFill.mapPin,
      OrderStatus.found => PhosphorIconsFill.checkCircle,
      _ => PhosphorIconsFill.car,
    };
    final accent = switch (order.status) {
      OrderStatus.open => AppColors.warning,
      OrderStatus.accepted => AppColors.success,
      OrderStatus.arrived => AppColors.success,
      OrderStatus.found => AppColors.primary,
      _ => AppColors.grey,
    };

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.lightGrey),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left-accent strip + main row
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding:
                            const EdgeInsets.fromLTRB(14, 14, 14, 12),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: AppColors.lightGrey),
                              ),
                              child: Icon(
                                statusIcon,
                                size: 17,
                                color: AppColors.black,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    statusLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.black,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${order.fromRegionName ?? '—'} → ${order.toRegionName ?? '—'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.charcoal,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.black,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'home_active_view'.tr(),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    PhosphorIconsBold.arrowRight,
                                    size: 11,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (order.passengerPrice != null) ...[
                Container(
                  height: 1,
                  color: AppColors.lightGrey,
                  margin: const EdgeInsets.only(left: 4),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 16, 12),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.tag,
                        size: 13,
                        color: AppColors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'price_format'.tr(
                          namedArgs: {
                            'price': _formatPrice(order.passengerPrice!),
                          },
                        ),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Where-to bottom sheet.
// ============================================================
class _WhereToSheet extends StatefulWidget {
  const _WhereToSheet({
    required this.getFromRegion,
    required this.getFromDistrict,
    required this.getToRegion,
    required this.getPinAddressA,
    required this.getPinAddressB,
    required this.onPickFrom,
    required this.onPickFromDistrict,
    required this.onPickTo,
    required this.onPickOnMap,
    required this.onSwap,
    required this.onClearAll,
    required this.onContinue,
  });

  final Region? Function() getFromRegion;
  final District? Function() getFromDistrict;
  final Region? Function() getToRegion;
  final String? Function() getPinAddressA;
  final String? Function() getPinAddressB;
  final Future<void> Function(StateSetter) onPickFrom;
  final Future<void> Function(StateSetter) onPickFromDistrict;
  final Future<void> Function(StateSetter) onPickTo;
  final VoidCallback onPickOnMap;
  final VoidCallback onSwap;
  final VoidCallback onClearAll;
  final VoidCallback onContinue;

  @override
  State<_WhereToSheet> createState() => _WhereToSheetState();
}

class _WhereToSheetState extends State<_WhereToSheet> {
  @override
  Widget build(BuildContext context) {
    final fromR = widget.getFromRegion();
    final fromD = widget.getFromDistrict();
    final toR = widget.getToRegion();
    final pinA = widget.getPinAddressA();
    final pinB = widget.getPinAddressB();

    final fromValue = pinA != null && pinA.isNotEmpty
        ? pinA
        : (fromR?.name ?? 'home_sheet_from_placeholder'.tr());
    final toValue = pinB != null && pinB.isNotEmpty
        ? pinB
        : (toR?.name ?? 'home_sheet_to_placeholder'.tr());
    final canContinue = fromR != null && toR != null && fromR.id != toR.id;
    final hasAny =
        fromR != null || toR != null || pinA != null || pinB != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'home_sheet_title'.tr(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (hasAny)
                      GestureDetector(
                        onTap: () {
                          widget.onClearAll();
                          setState(() {});
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 6),
                          child: Text(
                            'home_sheet_clear'.tr(),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.charcoal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _SheetRow(
                  dotColor: AppColors.success,
                  label: 'home_sheet_from_label'.tr(),
                  value: fromValue,
                  highlighted: fromR != null || (pinA?.isNotEmpty ?? false),
                  onTap: () async {
                    await widget.onPickFrom(setState);
                  },
                ),
                if (fromR != null && (pinA == null || pinA.isEmpty))
                  Padding(
                    padding: const EdgeInsets.only(left: 30, top: 6),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () async {
                        await widget.onPickFromDistrict(setState);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: fromD != null
                              ? AppColors.primary.withValues(alpha: 0.18)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: fromD != null
                                ? AppColors.primary.withValues(alpha: 0.4)
                                : AppColors.lightGrey,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsRegular.mapPinArea,
                              size: 12,
                              color: fromD != null
                                  ? AppColors.black
                                  : AppColors.grey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              fromD?.name ??
                                  'home_sheet_district_optional'.tr(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: fromD != null
                                    ? AppColors.black
                                    : AppColors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Container(
                          width: 2,
                          height: 14,
                          color: AppColors.lightGrey,
                        ),
                      ),
                      const Spacer(),
                      Material(
                        color: AppColors.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            widget.onSwap();
                            setState(() {});
                          },
                          child: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.lightGrey),
                            ),
                            child: Icon(
                              PhosphorIconsRegular.arrowsDownUp,
                              size: 14,
                              color: AppColors.black,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _SheetRow(
                  dotColor: AppColors.error,
                  square: true,
                  label: 'home_sheet_to_label'.tr(),
                  value: toValue,
                  highlighted: toR != null || (pinB?.isNotEmpty ?? false),
                  onTap: () async {
                    await widget.onPickTo(setState);
                  },
                ),
                const SizedBox(height: 14),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: widget.onPickOnMap,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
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
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.lightGrey),
                            ),
                            child: Icon(
                              PhosphorIconsRegular.mapTrifold,
                              size: 14,
                              color: AppColors.black,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'home_sheet_pick_on_map'.tr(),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.black,
                              ),
                            ),
                          ),
                          Icon(
                            PhosphorIconsRegular.arrowUpRight,
                            size: 14,
                            color: AppColors.grey,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _ContinueButton(
                  enabled: canContinue,
                  onTap: widget.onContinue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.dotColor,
    required this.label,
    required this.value,
    required this.highlighted,
    required this.onTap,
    this.square = false,
  });

  final Color dotColor;
  final String label;
  final String value;
  final bool highlighted;
  final VoidCallback onTap;
  final bool square;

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
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: square ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: square ? BorderRadius.circular(2) : null,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.grey,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: highlighted
                            ? AppColors.black
                            : AppColors.charcoal,
                        fontWeight: highlighted
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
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

// ============================================================
// Save place prompt sheet.
// ============================================================
class _SavePlacePromptSheet extends StatelessWidget {
  const _SavePlacePromptSheet({
    required this.label,
    required this.onPickOnMap,
  });

  final String label;
  final VoidCallback onPickOnMap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'home_saved_set_place'.tr(namedArgs: {'label': label}),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.black,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'home_saved_pick_subtitle'.tr(),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: onPickOnMap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        PhosphorIconsBold.mapPin,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'home_saved_pick_action'.tr(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedPlaceMenu extends StatelessWidget {
  const _SavedPlaceMenu({
    required this.label,
    required this.address,
    required this.onChange,
    required this.onRemove,
  });

  final String label;
  final String address;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.black,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                address,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              _MenuTile(
                icon: PhosphorIconsRegular.pencilSimple,
                label: 'home_saved_set_place'
                    .tr(namedArgs: {'label': label}),
                onTap: onChange,
              ),
              const SizedBox(height: 8),
              _MenuTile(
                icon: PhosphorIconsRegular.trash,
                label: 'home_saved_remove'.tr(),
                destructive: true,
                onTap: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.error : AppColors.black;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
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

class _SlotChooserSheet extends StatelessWidget {
  const _SlotChooserSheet({
    required this.slots,
    required this.labels,
    required this.onPick,
  });
  final List<SavedPlaceSlot> slots;
  final Map<SavedPlaceSlot, String> labels;
  final void Function(SavedPlaceSlot) onPick;

  IconData _iconFor(SavedPlaceSlot s) => switch (s) {
        SavedPlaceSlot.home => PhosphorIconsFill.house,
        SavedPlaceSlot.work => PhosphorIconsFill.briefcase,
        SavedPlaceSlot.airport => PhosphorIconsFill.airplaneTilt,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'home_saved_add'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 12),
              for (final s in slots) ...[
                _MenuTile(
                  icon: _iconFor(s),
                  label: labels[s] ?? '',
                  onTap: () => onPick(s),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Recent trips list.
// ============================================================
class _RecentTrips extends StatelessWidget {
  const _RecentTrips({required this.orders});
  final List<TripOrder> orders;

  @override
  Widget build(BuildContext context) {
    final shown = orders.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Row(
            children: [
              Text(
                'home_recent_title'.tr(),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.black,
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              if (shown.isNotEmpty)
                Text(
                  'home_recent_all'.tr(),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.grey,
                  ),
                ),
            ],
          ),
        ),
        if (shown.isEmpty)
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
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
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIconsRegular.clockCounterClockwise,
                    size: 18,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'home_recent_empty'.tr(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.charcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: shown.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final o = shown[i];
                return _RecentTripCard(
                  order: o,
                  onTap: () => context.push(RouteNames.orderDetail(o.id)),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _RecentTripCard extends StatelessWidget {
  const _RecentTripCard({required this.order, required this.onTap});
  final TripOrder order;
  final VoidCallback onTap;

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

  String _statusText() => switch (order.status) {
        OrderStatus.found => 'orders_status_completed'.tr(),
        OrderStatus.cancelled => 'orders_status_cancelled'.tr(),
        OrderStatus.expired => 'orders_status_expired'.tr(),
        _ => '',
      };

  Color _statusColor() => switch (order.status) {
        OrderStatus.found => AppColors.success,
        OrderStatus.cancelled => AppColors.error,
        OrderStatus.expired => AppColors.grey,
        _ => AppColors.grey,
      };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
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
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _statusColor(),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _statusText(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _statusColor(),
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 2,
                          height: 16,
                          color: AppColors.lightGrey,
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.fromRegionName ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.black,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            order.toRegionName ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    if (order.passengerPrice != null) ...[
                      Text(
                        'price_format'.tr(
                          namedArgs: {
                            'price': _formatPrice(order.passengerPrice!),
                          },
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                        ),
                      ),
                    ],
                    const Spacer(),
                    Icon(
                      PhosphorIconsRegular.arrowRight,
                      size: 14,
                      color: AppColors.grey,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
