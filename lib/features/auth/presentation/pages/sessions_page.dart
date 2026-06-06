import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/session.dart';
import '../bloc/sessions/sessions_bloc.dart';

class SessionsPage extends StatelessWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SessionsBloc>()..add(const SessionsLoadRequested()),
      child: const _SessionsView(),
    );
  }
}

class _SessionsView extends StatelessWidget {
  const _SessionsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('sessions_title'.tr())),
      body: BlocConsumer<SessionsBloc, SessionsState>(
        listenWhen: (p, n) =>
            p.errorMessage != n.errorMessage && n.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage ?? 'error_unknown'.tr())),
          );
        },
        builder: (context, state) {
          if (state.status == SessionsStatus.loading && state.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == SessionsStatus.failure && state.items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(state.errorMessage ?? 'error_unknown'.tr()),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => context.read<SessionsBloc>().add(
                        const SessionsLoadRequested(),
                      ),
                      child: Text('retry'.tr()),
                    ),
                  ],
                ),
              ),
            );
          }
          if (state.items.isEmpty) {
            return Center(child: Text('sessions_empty'.tr()));
          }
          return RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: Colors.white,
            onRefresh: () async {
              context.read<SessionsBloc>().add(const SessionsLoadRequested());
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final s = state.items[i];
                final isDeleting = state.deletingId == s.id;
                return _SessionTile(session: s, isDeleting: isDeleting);
              },
            ),
          );
        },
      ),
    );
  }
}

String _formatDate(DateTime dt) {
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

class _SessionTile extends StatelessWidget {
  final Session session;
  final bool isDeleting;

  const _SessionTile({required this.session, required this.isDeleting});

  IconData _iconFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('ios') || n.contains('iphone') || n.contains('mac')) {
      return Icons.phone_iphone_rounded;
    }
    if (n.contains('android')) return Icons.phone_android_rounded;
    if (n.contains('windows') || n.contains('linux')) {
      return Icons.laptop_mac_rounded;
    }
    return Icons.devices_other_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final name = session.deviceName ?? session.deviceId ?? session.id;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: session.isCurrent
              ? AppColors.primary.withValues(alpha: 0.5)
              : AppColors.lightGrey,
          width: session.isCurrent ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: session.isCurrent
                ? AppColors.primary.withValues(alpha: 0.15)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _iconFor(name),
            color: session.isCurrent ? AppColors.black : AppColors.charcoal,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: session.isCurrent
              ? Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'sessions_current'.tr(),
                      style: const TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                )
              : session.lastActiveAt != null
              ? Text(
                  _formatDate(session.lastActiveAt!),
                  style: const TextStyle(color: AppColors.grey, fontSize: 13),
                )
              : null,
        ),
        trailing: isDeleting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : null,
      ),
    );
  }
}
