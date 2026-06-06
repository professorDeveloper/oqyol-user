import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/order.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.dense = false});

  final OrderStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = _styleFor(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: dense ? 10 : 11,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  (String, Color, Color) _styleFor(OrderStatus s) {
    switch (s) {
      case OrderStatus.open:
        return (
          'Looking for driver',
          const Color(0xFF8A6A00),
          const Color(0xFFFFF4D6),
        );
      case OrderStatus.accepted:
        return (
          'Driver on the way',
          const Color(0xFF1A73E8),
          const Color(0xFFE3F0FF),
        );
      case OrderStatus.arrived:
        return (
          'Driver arrived',
          const Color(0xFF15803D),
          const Color(0xFFDCFCE7),
        );
      case OrderStatus.found:
        return (
          'Completed',
          const Color(0xFF0F5132),
          const Color(0xFFD1FADF),
        );
      case OrderStatus.completed:
        return (
          'Completed',
          AppColors.charcoal,
          AppColors.surface,
        );
      case OrderStatus.cancelled:
        return (
          'Cancelled',
          AppColors.grey,
          AppColors.surface,
        );
      case OrderStatus.expired:
        return (
          'Expired',
          AppColors.grey,
          AppColors.surface,
        );
      case OrderStatus.disputed:
        return (
          'Disputed',
          AppColors.error,
          const Color(0xFFFDECEC),
        );
      case OrderStatus.unknown:
        return ('—', AppColors.grey, AppColors.surface);
    }
  }
}
