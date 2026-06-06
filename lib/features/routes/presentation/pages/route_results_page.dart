import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../orders/domain/entities/order_draft.dart';
import '../../../orders/presentation/bloc/order_draft_cubit.dart';
import '../../../orders/presentation/widgets/create_order_sheet.dart';
import '../../domain/entities/trip_route.dart';
import '../bloc/routes_cubit.dart';

class RouteResultsPage extends StatelessWidget {
  const RouteResultsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final draft = sl<OrderDraftCubit>().state;
        final cubit = sl<RoutesCubit>();
        if (draft.fromRegionId != null && draft.toRegionId != null) {
          cubit.load(
            fromRegionId: draft.fromRegionId!,
            toRegionId: draft.toRegionId!,
          );
        }
        return cubit;
      },
      child: const _RouteResultsView(),
    );
  }
}

class _RouteResultsView extends StatelessWidget {
  const _RouteResultsView();

  @override
  Widget build(BuildContext context) {
    final draft = sl<OrderDraftCubit>().state;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Available routes'),
      ),
      body: Column(
        children: [
          _DraftSummary(draft: draft),
          const SizedBox(height: 8),
          Expanded(
            child: BlocBuilder<RoutesCubit, RoutesState>(
              builder: (context, state) {
                switch (state.status) {
                  case RoutesStatus.initial:
                  case RoutesStatus.loading:
                    return const _LoadingState();
                  case RoutesStatus.empty:
                    return const _EmptyState();
                  case RoutesStatus.failure:
                    return _FailureState(
                      message: state.errorMessage,
                      onRetry: () => context.read<RoutesCubit>().load(
                            fromRegionId: draft.fromRegionId!,
                            toRegionId: draft.toRegionId!,
                          ),
                    );
                  case RoutesStatus.loaded:
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: state.routes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _RouteCard(
                        route: state.routes[i],
                        onTap: () => _onSelect(context, state.routes[i]),
                      ),
                    );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onSelect(BuildContext context, TripRoute route) async {
    sl<OrderDraftCubit>().selectRoute(
      routeId: route.id,
      basePrice: route.basePrice ?? 0,
    );
    await showCreateOrderSheet(context);
  }
}

class _DraftSummary extends StatelessWidget {
  const _DraftSummary({required this.draft});

  final OrderDraft draft;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Row(
        children: [
          Icon(PhosphorIconsFill.circle, size: 10, color: AppColors.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              draft.pickupAddress ?? draft.fromRegionName ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            PhosphorIconsRegular.arrowRight,
            size: 14,
            color: AppColors.grey,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              draft.dropoffAddress ?? draft.toRegionName ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Icon(PhosphorIconsFill.mapPin, size: 12, color: AppColors.error),
        ],
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.route, required this.onTap});

  final TripRoute route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                      '${route.fromRegionName} → ${route.toRegionName}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                  if (route.basePrice != null)
                    Text(
                      "from ${_formatPrice(route.basePrice!)} so'm",
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.black,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (route.distanceKm != null) ...[
                    Icon(
                      PhosphorIconsRegular.path,
                      size: 14,
                      color: AppColors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${route.distanceKm!.round()} km',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.charcoal,
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  if (route.estimatedMinutes != null) ...[
                    Icon(
                      PhosphorIconsRegular.clock,
                      size: 14,
                      color: AppColors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '~${route.estimatedMinutes!} min',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'Choose this route',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    PhosphorIconsRegular.arrowRight,
                    size: 14,
                    color: AppColors.black,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPrice(int price) {
    final s = price.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      buf.write(s[i]);
      final left = s.length - i - 1;
      if (left > 0 && left % 3 == 0) buf.write(' ');
    }
    return buf.toString();
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Finding routes…',
            style: TextStyle(fontSize: 13, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PhosphorIconsRegular.mapTrifold,
            size: 44,
            color: AppColors.lightGrey,
          ),
          const SizedBox(height: 14),
          const Text(
            'No routes yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "We don't have a published route between these regions. Try a different destination.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

class _FailureState extends StatelessWidget {
  const _FailureState({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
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
    );
  }
}
