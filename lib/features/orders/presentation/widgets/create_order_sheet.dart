import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/order_draft.dart';
import '../bloc/create_order_cubit.dart';
import '../bloc/order_draft_cubit.dart';

Future<void> showCreateOrderSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<OrderDraftCubit>()),
        BlocProvider(create: (_) => sl<CreateOrderCubit>()),
      ],
      child: const _CreateOrderSheet(),
    ),
  );
}

class _CreateOrderSheet extends StatelessWidget {
  const _CreateOrderSheet();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateOrderCubit, CreateOrderState>(
      listener: (context, state) {
        if (state.status == CreateOrderStatus.success) {
          final orderId = state.createdOrderId;
          Navigator.of(context).pop();
          sl<OrderDraftCubit>().reset();
          if (orderId != null && orderId.isNotEmpty) {
            context.go(RouteNames.orderDetail(orderId));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Order created! Drivers will see it shortly.'),
              ),
            );
          }
        } else if (state.status == CreateOrderStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? 'error_unknown'.tr()),
            ),
          );
        }
      },
      builder: (context, createState) {
        final submitting = createState.status == CreateOrderStatus.submitting;
        return BlocBuilder<OrderDraftCubit, OrderDraft>(
          builder: (context, draft) {
            final basePrice = draft.basePrice ?? 0;
            final priceMin = (basePrice * 0.5).round().clamp(1, 1 << 31);
            final priceMax = basePrice <= 0
                ? 1000000
                : (basePrice * 3).round().clamp(priceMin + 1, 1 << 31);
            final currentPrice = (draft.passengerPrice ?? basePrice)
                .clamp(priceMin, priceMax);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                        'Confirm your trip',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _RouteLine(draft: draft),
                      const SizedBox(height: 18),
                      _SeatsRow(
                        seats: draft.seatsRequested,
                        onChanged: (v) => context
                            .read<OrderDraftCubit>()
                            .setSeats(v),
                      ),
                      const SizedBox(height: 18),
                      _PriceSection(
                        price: currentPrice,
                        min: priceMin,
                        max: priceMax,
                        basePrice: basePrice,
                        onChanged: (v) => context
                            .read<OrderDraftCubit>()
                            .setPrice(v),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: submitting
                              ? null
                              : () => context
                                  .read<CreateOrderCubit>()
                                  .submit(draft),
                          child: submitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppColors.onPrimary,
                                  ),
                                )
                              : Text(
                                  submitting ? 'Creating…' : 'Create order',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({required this.draft});

  final OrderDraft draft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(
            icon: PhosphorIconsFill.circle,
            iconColor: AppColors.success,
            label: 'Pickup',
            value: draft.pickupAddress ?? draft.fromRegionName ?? '—',
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
            child: Container(width: 2, height: 18, color: AppColors.lightGrey),
          ),
          _line(
            icon: PhosphorIconsFill.mapPin,
            iconColor: AppColors.error,
            label: 'Destination',
            value: draft.dropoffAddress ?? draft.toRegionName ?? '—',
          ),
        ],
      ),
    );
  }

  Widget _line({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Icon(icon, size: 12, color: iconColor),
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
}

class _SeatsRow extends StatelessWidget {
  const _SeatsRow({required this.seats, required this.onChanged});

  final int seats;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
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

class _PriceSection extends StatelessWidget {
  const _PriceSection({
    required this.price,
    required this.min,
    required this.max,
    required this.basePrice,
    required this.onChanged,
  });

  final int price;
  final int min;
  final int max;
  final int basePrice;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Your offer',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            const Spacer(),
            Text(
              "${_format(price)} so'm",
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.black,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.black,
            inactiveTrackColor: AppColors.lightGrey,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.18),
            trackHeight: 4,
          ),
          child: Slider(
            value: price.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: 24,
            onChanged: (v) {
              final stepped = (v / 1000).round() * 1000;
              onChanged(stepped.clamp(min, max));
            },
          ),
        ),
        const Text(
          'Drivers see this and can accept or counter-offer.',
          style: TextStyle(fontSize: 12, color: AppColors.grey),
        ),
      ],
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
