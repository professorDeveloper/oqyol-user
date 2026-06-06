import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/dispute.dart';
import '../bloc/disputes_cubit.dart';

class DisputesPage extends StatelessWidget {
  const DisputesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DisputesCubit>(
      create: (_) => sl<DisputesCubit>()..load(),
      child: const _DisputesView(),
    );
  }
}

class _DisputesView extends StatelessWidget {
  const _DisputesView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My complaints'),
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: () async {
          await context.push(RouteNames.createDispute);
          if (context.mounted) context.read<DisputesCubit>().load();
        },
        icon: Icon(PhosphorIconsRegular.plus, size: 18),
        label: const Text('New complaint'),
      ),
      body: BlocBuilder<DisputesCubit, DisputesState>(
        builder: (context, state) {
          switch (state.status) {
            case DisputesStatus.loading:
            case DisputesStatus.initial:
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            case DisputesStatus.failure:
              return _Centered(
                icon: PhosphorIconsRegular.warningCircle,
                title: 'Could not load complaints',
                subtitle: state.errorMessage,
                onRetry: () => context.read<DisputesCubit>().load(),
              );
            case DisputesStatus.empty:
              return const _Centered(
                icon: PhosphorIconsRegular.chatCircleText,
                title: 'No complaints yet',
                subtitle: 'If something went wrong on a trip, you can report it here.',
              );
            case DisputesStatus.loaded:
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => context.read<DisputesCubit>().load(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                  itemCount: state.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _DisputeCard(dispute: state.items[i]),
                ),
              );
          }
        },
      ),
    );
  }
}

class _DisputeCard extends StatelessWidget {
  const _DisputeCard({required this.dispute});
  final Dispute dispute;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  dispute.reason,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.black,
                  ),
                ),
              ),
              _StatusChip(status: dispute.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            dispute.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.charcoal),
          ),
          if (dispute.resolution != null && dispute.resolution!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(PhosphorIconsRegular.sealCheck,
                      size: 16, color: AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dispute.resolution!,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.charcoal),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            _formatDate(dispute.createdAt),
            style: const TextStyle(fontSize: 11, color: AppColors.grey),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    final local = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}.${two(local.month)}.${local.year} ${two(local.hour)}:${two(local.minute)}';
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final DisputeStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      DisputeStatus.open => (AppColors.warning, 'Open'),
      DisputeStatus.reviewing => (AppColors.primaryDark, 'Reviewing'),
      DisputeStatus.resolved => (AppColors.success, 'Resolved'),
      DisputeStatus.rejected => (AppColors.error, 'Rejected'),
      DisputeStatus.unknown => (AppColors.grey, 'Unknown'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.lightGrey),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.grey),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}
