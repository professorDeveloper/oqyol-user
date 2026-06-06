import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/routing/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../orders/domain/entities/order.dart';
import '../../../../orders/presentation/bloc/my_orders_cubit.dart';
import '../../../../orders/presentation/widgets/status_chip.dart';

class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key});

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final MyOrdersCubit _cubit;

  // Backend status semantics: FOUND = successfully completed trip (commission
  // captured), there is no separate COMPLETED status.
  static const _activeStatuses = ['OPEN', 'ACCEPTED', 'ARRIVED'];
  static const _historyStatuses = <String>['FOUND'];
  static const _cancelledStatuses = ['CANCELLED', 'EXPIRED'];

  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    _cubit = sl<MyOrdersCubit>();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(_onTabChange);
    _loadFor(0);
  }

  void _onTabChange() {
    if (!_tabController.indexIsChanging) {
      setState(() => _currentTab = _tabController.index);
      _loadFor(_tabController.index);
    }
  }

  void _loadFor(int index) {
    switch (index) {
      case 0:
        _cubit.load(statusFilter: _activeStatuses);
      case 1:
        _cubit.load(statusFilter: _historyStatuses);
      case 2:
        _cubit.load(statusFilter: _cancelledStatuses);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChange);
    _tabController.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (_currentTab == i) return;
    setState(() => _currentTab = i);
    _tabController.animateTo(i);
    _loadFor(i);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Orders'),
          centerTitle: false,
          titleTextStyle: const TextStyle(
            color: AppColors.black,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _PillTabs(
                current: _currentTab,
                onChanged: _select,
                labels: const ['Active', 'History', 'Cancelled'],
              ),
            ),
          ),
        ),
        body: BlocConsumer<MyOrdersCubit, MyOrdersState>(
          listenWhen: (prev, curr) =>
              curr.errorMessage != null &&
              curr.errorMessage != prev.errorMessage &&
              curr.orders.isNotEmpty,
          listener: (context, state) {
            // Refresh paytida xato — ro'yxat qoladi, snackbar bilan xabardor qilamiz.
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? 'Refresh failed'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          builder: (context, state) {
            switch (state.status) {
              case OrdersListStatus.initial:
              case OrdersListStatus.loading:
                return const _SkeletonList();
              case OrdersListStatus.empty:
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async => _loadFor(_currentTab),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: _Empty(message: _emptyMessageFor(_currentTab)),
                      ),
                    ],
                  ),
                );
              case OrdersListStatus.failure:
                return _Failure(
                  message: state.errorMessage,
                  onRetry: () => _loadFor(_currentTab),
                );
              case OrdersListStatus.loaded:
                return Stack(
                  children: [
                    RefreshIndicator(
                      color: AppColors.primary,
                      backgroundColor: Colors.white,
                      onRefresh: () async => _loadFor(_currentTab),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                        itemCount: state.orders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final o = state.orders[i];
                          return _OrderCard(
                            order: o,
                            onTap: () =>
                                context.push(RouteNames.orderDetail(o.id)),
                          );
                        },
                      ),
                    ),
                    // Pollig/refresh paytida nozik chiziqli progressbar tepada.
                    if (state.refreshing)
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          backgroundColor: Colors.transparent,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                );
            }
          },
        ),
      ),
    );
  }

  String _emptyMessageFor(int idx) {
    switch (idx) {
      case 0:
        return 'No active trips. Plan a new one from Home.';
      case 1:
        return 'No completed trips yet.';
      case 2:
        return 'No cancelled trips.';
    }
    return 'orders_empty'.tr();
  }
}

class _PillTabs extends StatelessWidget {
  const _PillTabs({
    required this.current,
    required this.onChanged,
    required this.labels,
  });

  final int current;
  final ValueChanged<int> onChanged;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
                decoration: BoxDecoration(
                  color: i == current ? AppColors.black : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: i == current
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: () => onChanged(i),
                    borderRadius: BorderRadius.circular(10),
                    child: Center(
                      child: Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: i == current
                              ? Colors.white
                              : AppColors.charcoal,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});
  final TripOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showDriver = order.driver != null &&
        (order.status == OrderStatus.accepted ||
            order.status == OrderStatus.arrived);
    final showOtp = order.otpCode != null &&
        (order.status == OrderStatus.accepted ||
            order.status == OrderStatus.arrived);
    final showRateCta = order.status == OrderStatus.found && !order.ratedByMe;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${order.pickupAddress ?? order.fromRegionName ?? '—'}'
                      ' → '
                      '${order.dropoffAddress ?? order.toRegionName ?? '—'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(status: order.status, dense: true),
                ],
              ),
              const SizedBox(height: 10),
              // Meta qator: vaqt + narx + seat/rideType chiplari.
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (order.createdAt != null)
                    _MetaChip(
                      icon: PhosphorIconsRegular.clock,
                      label: _formatDate(order.createdAt!),
                    ),
                  if (order.passengerPrice != null)
                    Text(
                      "${_formatPrice(order.passengerPrice!)} so'm",
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.black,
                      ),
                    ),
                  if (order.seatsRequested > 0)
                    _MetaChip(
                      icon: PhosphorIconsRegular.userCircle,
                      label: '${order.seatsRequested} seat'
                          '${order.seatsRequested > 1 ? 's' : ''}',
                    ),
                  if (order.rideType != null)
                    _MetaChip(
                      icon: order.rideType == 'CARPOOL'
                          ? PhosphorIconsRegular.users
                          : PhosphorIconsRegular.user,
                      label: order.rideType == 'CARPOOL' ? 'Shared' : 'Solo',
                    ),
                ],
              ),
              if (showDriver) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.black,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          PhosphorIconsFill.userCircle,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.driver!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.black,
                              ),
                            ),
                            if (order.vehicle != null)
                              Text(
                                [
                                  order.vehicle!.model,
                                  if (order.vehicle!.plate != null)
                                    order.vehicle!.plate!,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.grey,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (order.driver!.rating != null) ...[
                        const SizedBox(width: 6),
                        Icon(
                          PhosphorIconsFill.star,
                          size: 12,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          order.driver!.rating!.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.black,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (showOtp) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.shieldCheck,
                        size: 13,
                        color: AppColors.black,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'OTP ',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.charcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        order.otpCode!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: AppColors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (showRateCta) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      PhosphorIconsFill.star,
                      size: 14,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Rate your trip',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      PhosphorIconsRegular.arrowRight,
                      size: 13,
                      color: AppColors.black,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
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

  String _formatDate(DateTime d) {
    final local = d.toLocal();
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mins = local.minute.toString().padLeft(2, '0');
    return '$dd.$mm · $hh:$mins';
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorIconsDuotone.clipboardText,
              size: 56,
              color: AppColors.lightGrey,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message, required this.onRetry});
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorIconsRegular.warning,
              size: 36,
              color: AppColors.error,
            ),
            const SizedBox(height: 12),
            Text(
              message ?? 'error_unknown'.tr(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.charcoal),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: onRetry,
              child: Text('retry'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kichik metadata chipi — vaqt, seat soni, ride type uchun.
class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.grey),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.grey),
        ),
      ],
    );
  }
}

/// Dastlabki yuklash uchun skeleton — 3 ta bo'sh karta jonli pulse bilan.
class _SkeletonList extends StatefulWidget {
  const _SkeletonList();

  @override
  State<_SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<_SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) {
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) {
            final alpha = 0.25 + (_ctrl.value * 0.45);
            final c = AppColors.lightGrey.withValues(alpha: alpha);
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.lightGrey),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(width: double.infinity, height: 12, color: c),
                  const SizedBox(height: 10),
                  _bar(width: 160, height: 10, color: c),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _bar(width: 70, height: 10, color: c),
                      const SizedBox(width: 10),
                      _bar(width: 50, height: 10, color: c),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _bar({required double width, required double height, required Color color}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
