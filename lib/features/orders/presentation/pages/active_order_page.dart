import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../map/data/mapbox_directions_service.dart';
import '../../domain/entities/order.dart';
import '../bloc/active_order_cubit.dart';
import '../widgets/rate_trip_sheet.dart';
import '../widgets/status_chip.dart';

class ActiveOrderPage extends StatelessWidget {
  const ActiveOrderPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<ActiveOrderCubit>(param1: orderId, param2: null)..start(),
      child: const _ActiveOrderView(),
    );
  }
}

class _ActiveOrderView extends StatefulWidget {
  const _ActiveOrderView();

  @override
  State<_ActiveOrderView> createState() => _ActiveOrderViewState();
}

class _ActiveOrderViewState extends State<_ActiveOrderView> {
  bool _ratePrompted = false;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ActiveOrderCubit, ActiveOrderState>(
      listener: (context, state) async {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
        }
        final order = state.order;
        if (!_ratePrompted &&
            order != null &&
            order.status.isSuccessful &&
            !order.ratedByMe) {
          _ratePrompted = true;
          await showRateTripSheet(
            context,
            onSubmit: (score, comment) async {
              return context.read<ActiveOrderCubit>().rate(
                    score: score,
                    comment: comment,
                  );
            },
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Your trip'),
            actions: [
              if (state.order != null)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(child: StatusChip(status: state.order!.status)),
                ),
            ],
          ),
          body: RefreshIndicator(
            color: AppColors.black,
            onRefresh: () => context.read<ActiveOrderCubit>().refresh(),
            child: _body(state),
          ),
        );
      },
    );
  }

  Widget _body(ActiveOrderState state) {
    if (state.status == ActiveOrderStatus.loading && state.order == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.black),
      );
    }
    if (state.status == ActiveOrderStatus.failure && state.order == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                PhosphorIconsRegular.warning,
                color: AppColors.error,
                size: 40,
              ),
              const SizedBox(height: 12),
              Text(
                state.errorMessage ?? 'error_unknown'.tr(),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.charcoal),
              ),
            ],
          ),
        ),
      );
    }
    final order = state.order!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        // Map preview — pickup va dropoff lat/lng mavjud bo'lsa.
        if (order.pickup != null && order.dropoff != null) ...[
          _TripMapPreview(pickup: order.pickup!, dropoff: order.dropoff!),
          const SizedBox(height: 14),
        ],
        _RouteCard(order: order),
        const SizedBox(height: 14),
        _statusSection(order, state),
        const SizedBox(height: 14),
        if (order.status.isActive)
          _CancelButton(
            cancelling: state.cancelling,
            onCancel: () => _confirmCancel(context),
          )
        else if (order.status.isTerminal)
          _BackHomeButton(),
      ],
    );
  }

  Widget _statusSection(TripOrder order, ActiveOrderState state) {
    switch (order.status) {
      case OrderStatus.open:
        return _FindingDriversSection(
          offers: state.offers,
          acceptingId: state.acceptingOfferId,
          onAccept: (offerId) async {
            final ok = await context
                .read<ActiveOrderCubit>()
                .acceptOffer(offerId);
            if (!context.mounted) return;
            if (ok) {
              // Driver assigned — stay on page, polling will refresh.
            }
          },
          onReject: (offerId) =>
              context.read<ActiveOrderCubit>().rejectOffer(offerId),
        );
      case OrderStatus.accepted:
      case OrderStatus.arrived:
        return _AssignedDriverSection(order: order);
      case OrderStatus.found:
      case OrderStatus.completed:
        return _CompletedSection(order: order);
      case OrderStatus.cancelled:
      case OrderStatus.expired:
        return _TerminalSection(
          title: order.status == OrderStatus.cancelled
              ? 'Trip cancelled'
              : 'Request expired',
          icon: PhosphorIconsRegular.xCircle,
          color: AppColors.grey,
        );
      case OrderStatus.disputed:
      case OrderStatus.unknown:
        return const SizedBox.shrink();
    }
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final controller = TextEditingController();
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Cancel this order?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    hintText: 'Tell us why (required)',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        child: const Text('Keep order'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          final r = controller.text.trim();
                          if (r.length < 3) {
                            ScaffoldMessenger.of(sheetCtx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Reason must be at least 3 characters.',
                                ),
                              ),
                            );
                            return;
                          }
                          Navigator.of(sheetCtx).pop(r);
                        },
                        child: const Text('Cancel order'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (reason == null || !context.mounted) return;
    await context.read<ActiveOrderCubit>().cancel(reason);
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.order});
  final TripOrder order;

  @override
  Widget build(BuildContext context) {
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
          _line(
            color: AppColors.success,
            label: 'Pickup',
            value: order.pickupAddress ?? order.fromRegionName ?? '—',
            iconFill: true,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
            child: Container(width: 2, height: 18, color: AppColors.lightGrey),
          ),
          _line(
            color: AppColors.error,
            label: 'Destination',
            value: order.dropoffAddress ?? order.toRegionName ?? '—',
            iconFill: false,
          ),
          if (order.passengerPrice != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.tag,
                    size: 14,
                    color: AppColors.charcoal,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "${_formatPrice(order.passengerPrice!)} so'm",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.black,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    PhosphorIconsRegular.userCircle,
                    size: 14,
                    color: AppColors.charcoal,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '× ${order.seatsRequested}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _line({
    required Color color,
    required String label,
    required String value,
    required bool iconFill,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Icon(
            iconFill ? PhosphorIconsFill.circle : PhosphorIconsFill.mapPin,
            size: 12,
            color: color,
          ),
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
}

class _FindingDriversSection extends StatelessWidget {
  const _FindingDriversSection({
    required this.offers,
    required this.acceptingId,
    required this.onAccept,
    required this.onReject,
  });

  final List<DriverOffer> offers;
  final String? acceptingId;
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onReject;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Row(
            children: [
              // Animated steering-wheel ikon — radial halqa bilan, "qidiruv"
              // hissi beradi (Material 3 spinning-C o'rniga).
              const _SearchingIcon(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Finding nearby drivers',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.black,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const _PulseDots(),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'We sent your request — drivers will offer to take you in a moment.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: const Text(
            'DRIVER OFFERS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.grey,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (offers.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.lightGrey),
            ),
            child: const Center(
              child: Text(
                'No offers yet. Hold tight.',
                style: TextStyle(fontSize: 13, color: AppColors.grey),
              ),
            ),
          )
        else
          ...offers.map(
            (o) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OfferCard(
                offer: o,
                accepting: acceptingId == o.id,
                disabled: acceptingId != null && acceptingId != o.id,
                onAccept: () => onAccept(o.id),
                onReject: () => onReject(o.id),
              ),
            ),
          ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.accepting,
    required this.disabled,
    required this.onAccept,
    required this.onReject,
  });

  final DriverOffer offer;
  final bool accepting;
  final bool disabled;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.surface,
                child: Icon(
                  PhosphorIconsRegular.user,
                  size: 22,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offer.driver.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black,
                      ),
                    ),
                    if (offer.driver.rating != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            PhosphorIconsFill.star,
                            size: 12,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            offer.driver.rating!.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.charcoal,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (offer.vehicle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          offer.vehicle!.model,
                          if (offer.vehicle!.color != null)
                            offer.vehicle!.color,
                          if (offer.vehicle!.plate != null)
                            '· ${offer.vehicle!.plate}',
                        ].whereType<String>().join(' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "${_format(offer.price)} so'm",
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.black,
                    ),
                  ),
                  if (offer.etaMinutes != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '~${offer.etaMinutes!} min away',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: disabled || accepting ? null : onReject,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(42),
                    side: const BorderSide(color: AppColors.lightGrey),
                    foregroundColor: AppColors.charcoal,
                  ),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: disabled || accepting ? null : onAccept,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(42),
                  ),
                  child: accepting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Text(
                          'Accept',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _format(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      buf.write(s[i]);
      final left = s.length - i - 1;
      if (left > 0 && left % 3 == 0) buf.write(' ');
    }
    return buf.toString();
  }
}

class _AssignedDriverSection extends StatelessWidget {
  const _AssignedDriverSection({required this.order});
  final TripOrder order;

  @override
  Widget build(BuildContext context) {
    final title = switch (order.status) {
      OrderStatus.accepted => 'Driver is on the way',
      OrderStatus.arrived => 'Driver has arrived',
      OrderStatus.found => 'On the trip',
      _ => 'Driver is on the way',
    };
    final color = switch (order.status) {
      OrderStatus.accepted => const Color(0xFF1A73E8),
      OrderStatus.arrived => const Color(0xFF15803D),
      OrderStatus.found => const Color(0xFF0F5132),
      _ => AppColors.black,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(height: 14),
              if (order.driver != null)
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.surface,
                      child: Icon(
                        PhosphorIconsRegular.user,
                        size: 26,
                        color: AppColors.charcoal,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.driver!.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.black,
                            ),
                          ),
                          if (order.driver!.rating != null) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(
                                  PhosphorIconsFill.star,
                                  size: 13,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  order.driver!.rating!.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.charcoal,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (order.vehicle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              [
                                order.vehicle!.model,
                                if (order.vehicle!.color != null)
                                  order.vehicle!.color,
                                if (order.vehicle!.plate != null)
                                  '· ${order.vehicle!.plate}',
                              ].whereType<String>().join(' '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (order.driver?.phone != null)
                      IconButton(
                        onPressed: () {/* hook tel: scheme later */},
                        icon: Icon(
                          PhosphorIconsRegular.phoneCall,
                          color: AppColors.black,
                        ),
                      ),
                  ],
                ),
              if (order.otpCode != null &&
                  (order.status == OrderStatus.accepted ||
                      order.status == OrderStatus.arrived)) ...[
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Share this code with the driver',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.charcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        order.otpCode!,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.black,
                          letterSpacing: 8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CompletedSection extends StatelessWidget {
  const _CompletedSection({required this.order});
  final TripOrder order;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        children: [
          Icon(
            PhosphorIconsFill.checkCircle,
            size: 44,
            color: AppColors.success,
          ),
          const SizedBox(height: 10),
          const Text(
            'Trip completed',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.black,
            ),
          ),
          if (!order.ratedByMe) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => showRateTripSheet(
                context,
                onSubmit: (score, comment) async {
                  return context.read<ActiveOrderCubit>().rate(
                        score: score,
                        comment: comment,
                      );
                },
              ),
              child: const Text('Rate your trip'),
            ),
          ],
        ],
      ),
    );
  }
}

class _TerminalSection extends StatelessWidget {
  const _TerminalSection({
    required this.title,
    required this.icon,
    required this.color,
  });
  final String title;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: color),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.cancelling, required this.onCancel});
  final bool cancelling;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        onPressed: cancelling ? null : onCancel,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: AppColors.error, width: 1.4),
          foregroundColor: AppColors.error,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: cancelling
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.error,
                ),
              )
            : const Text(
                'Cancel order',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}

class _BackHomeButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ElevatedButton(
        onPressed: () => context.go(RouteNames.home),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
        ),
        child: const Text('Back to home'),
      ),
    );
  }
}

/// Pickup va dropoff orasidagi yo'lni xaritada ko'rsatadi. Polyline hozircha
/// to'g'ri chiziq (Mapbox Directions kerak bo'lsa keyinroq qo'shamiz).
class _TripMapPreview extends StatefulWidget {
  const _TripMapPreview({required this.pickup, required this.dropoff});
  final LatLng pickup;
  final LatLng dropoff;

  @override
  State<_TripMapPreview> createState() => _TripMapPreviewState();
}

class _TripMapPreviewState extends State<_TripMapPreview> {
  late final MapController _controller;
  bool _fitted = false;
  List<LatLng> _polyline = const [];
  bool _loadingRoute = false;

  @override
  void initState() {
    super.initState();
    _controller = MapController();
    _fetchPolyline();
  }

  @override
  void didUpdateWidget(_TripMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Pickup/dropoff o'zgarsa (kamdan-kam), yo'lni qayta yuklaymiz.
    if (oldWidget.pickup != widget.pickup ||
        oldWidget.dropoff != widget.dropoff) {
      _polyline = const [];
      _fetchPolyline();
    }
  }

  Future<void> _fetchPolyline() async {
    setState(() => _loadingRoute = true);
    try {
      final res = await sl<MapboxDirectionsService>().getDriving(
        from: widget.pickup,
        to: widget.dropoff,
      );
      if (!mounted) return;
      setState(() {
        _polyline = res.points;
        _loadingRoute = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRoute = false);
    }
  }

  void _fit() {
    if (_fitted) return;
    if (widget.pickup.latitude == widget.dropoff.latitude &&
        widget.pickup.longitude == widget.dropoff.longitude) {
      // Bir xil nuqta — bounds yarata olmaymiz, faqat shu nuqta atrofiga zoom.
      _controller.move(widget.pickup, 12);
      _fitted = true;
      return;
    }
    final bounds = LatLngBounds.fromPoints([widget.pickup, widget.dropoff]);
    try {
      _controller.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(40, 50, 40, 50),
        ),
      );
      _fitted = true;
    } catch (_) {
      // Map hali tayyor emas — keyingi frame'da qayta urinamiz.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fit();
      });
    }
  }

  // initialCameraFit dastlab ikkala marker ko'rinishi uchun qulayroq —
  // _fit() ni manual chaqirishga ehtiyoj qolmaydi.
  CameraFit _initialFit() {
    if (widget.pickup.latitude == widget.dropoff.latitude &&
        widget.pickup.longitude == widget.dropoff.longitude) {
      return CameraFit.coordinates(
        coordinates: [widget.pickup],
        padding: const EdgeInsets.fromLTRB(40, 50, 40, 50),
        maxZoom: 12,
      );
    }
    return CameraFit.bounds(
      bounds: LatLngBounds.fromPoints([widget.pickup, widget.dropoff]),
      padding: const EdgeInsets.fromLTRB(40, 50, 40, 50),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 180,
        child: FlutterMap(
          mapController: _controller,
          options: MapOptions(
            // initialCameraFit map yuklanishi bilan to'g'ri kadrlash beradi —
            // qayta refresh kerak emas, birinchi marta ham ko'rsatadi.
            initialCameraFit: _initialFit(),
            initialZoom: 9,
            minZoom: 5,
            maxZoom: 18,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
            onMapReady: _fit,
          ),
          children: [
            TileLayer(
              urlTemplate: ApiConstants.mapboxTileUrl(),
              userAgentPackageName: 'uz.oqyol.passenger',
              tileSize: 512,
              zoomOffset: -1,
              retinaMode: true,
            ),
            if (_polyline.length >= 2)
              // O4 confirm kabi 3-qatlamli polyline: tashqi oq (outline) +
              // qora (kontur) + sariq (asosiy yo'l).
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _polyline,
                    color: Colors.white,
                    strokeWidth: 9,
                  ),
                  Polyline(
                    points: _polyline,
                    color: AppColors.black,
                    strokeWidth: 5,
                  ),
                  Polyline(
                    points: _polyline,
                    color: AppColors.primary,
                    strokeWidth: 3,
                  ),
                ],
              )
            else
              // Yo'l yuklanmagunga qadar dashed to'g'ri chiziq fallback.
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [widget.pickup, widget.dropoff],
                    color: AppColors.black,
                    strokeWidth: 3,
                    pattern: StrokePattern.dashed(segments: const [6, 4]),
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                Marker(
                  point: widget.pickup,
                  width: 26,
                  height: 26,
                  child: const _MapDot(color: AppColors.success),
                ),
                Marker(
                  point: widget.dropoff,
                  width: 26,
                  height: 26,
                  child: const _MapDot(color: AppColors.error),
                ),
              ],
            ),
            // Yo'l yuklanyapti — kichik indikator yuqori-o'ng burchakda.
            if (_loadingRoute)
              const Positioned(
                top: 8,
                right: 8,
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.black,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapDot extends StatelessWidget {
  const _MapDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

/// "Finding drivers" uchun ikona — sariq fonli ikon + tashqi halqa
/// kengayib so'nadi. Material 3 broken-circle progress'dan toza.
class _SearchingIcon extends StatefulWidget {
  const _SearchingIcon();

  @override
  State<_SearchingIcon> createState() => _SearchingIconState();
}

class _SearchingIconState extends State<_SearchingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final t = _ctrl.value;
        return SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Tashqi sekin so'nuvchi halqa.
              Container(
                width: 28 + t * 14,
                height: 28 + t * 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.28 * (1 - t)),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIconsFill.steeringWheel,
                  size: 16,
                  color: AppColors.black,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Inline jonli "•••" indikator — driver kutilayotganini ko'rsatadi.
class _PulseDots extends StatefulWidget {
  const _PulseDots();

  @override
  State<_PulseDots> createState() => _PulseDotsState();
}

class _PulseDotsState extends State<_PulseDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = (_ctrl.value + i * 0.18) % 1.0;
            final alpha = 0.25 + (1 - (t * 2 - 1).abs()) * 0.75;
            return Padding(
              padding: EdgeInsets.only(right: i < 2 ? 3 : 0),
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: alpha),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
