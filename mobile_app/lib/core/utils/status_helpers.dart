import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/borrow_order.dart';
import '../theme/app_theme.dart';

String orderStatusLabel(BuildContext context, OrderStatus status) {
  return switch (status) {
    OrderStatus.pending => context.tr('statusPreparing'),
    OrderStatus.approved => context.tr('statusShipped'),
    OrderStatus.active => context.tr('statusReceived'),
    OrderStatus.completed => context.tr('statusReturned'),
    OrderStatus.rejected => context.tr('statusRejected'),
  };
}

Color orderStatusColor(OrderStatus status) {
  return switch (status) {
    OrderStatus.pending => AppColors.warning,
    OrderStatus.approved => AppColors.info,
    OrderStatus.active => AppColors.success,
    OrderStatus.completed => AppColors.muted,
    OrderStatus.rejected => AppColors.danger,
  };
}

IconData orderStatusIcon(OrderStatus status) {
  return switch (status) {
    OrderStatus.pending => Icons.hourglass_top_rounded,
    OrderStatus.approved => Icons.local_shipping_outlined,
    OrderStatus.active => Icons.auto_stories_outlined,
    OrderStatus.completed => Icons.assignment_turned_in_outlined,
    OrderStatus.rejected => Icons.cancel_outlined,
  };
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color, this.icon});

  factory StatusChip.order(BuildContext context, OrderStatus status) {
    return StatusChip(
      label: orderStatusLabel(context, status),
      color: orderStatusColor(status),
      icon: orderStatusIcon(status),
    );
  }

  factory StatusChip.payment(BuildContext context, PaymentStatus status) {
    final paid = status == PaymentStatus.paid;
    return StatusChip(
      label: context.tr(paid ? 'paid' : 'unpaid'),
      color: paid ? AppColors.success : AppColors.danger,
      icon: paid ? Icons.check_circle_outline : Icons.error_outline,
    );
  }

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.quantity});

  final int quantity;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (quantity) {
      <= 0 => (AppColors.danger, context.tr('outOfStock')),
      <= 2 => (AppColors.warning, context.tr('lowStock')),
      _ => (AppColors.success, context.tr('availableNow')),
    };

    return StatusChip(
      label: label,
      color: color,
      icon: quantity <= 0 ? Icons.block : Icons.inventory_2_outlined,
    );
  }
}
