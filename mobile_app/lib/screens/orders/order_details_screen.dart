import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/status_helpers.dart';
import '../../l10n/app_localizations.dart';
import '../../models/borrow_order.dart';
import '../../providers/auth_provider.dart';
import '../../providers/orders_provider.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/error_view.dart';
import '../../widgets/feedback.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  BorrowOrder? _order;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final order = await context.read<OrdersProvider>().fetchOrder(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _updateStatus(OrderStatus status) async {
    final order = _order;
    if (order == null) return;

    if (status == OrderStatus.completed || status == OrderStatus.rejected) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(context.tr('updateStatus')),
          content: Text(context.tr('confirmStatusBody')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(context.tr('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(context.tr('confirm'))),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    if (!mounted) return;
    setState(() => _busy = true);
    final ordersProvider = context.read<OrdersProvider>();

    try {
      final updated = await ordersProvider.updateStatus(order.id, status);
      if (!mounted) return;
      setState(() => _order = updated);
      showAppSnack(context, context.tr('statusUpdated'));
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _togglePayment() async {
    final order = _order;
    if (order == null) return;

    setState(() => _busy = true);

    try {
      final next = order.paymentStatus == PaymentStatus.paid ? PaymentStatus.unpaid : PaymentStatus.paid;
      final updated = await context.read<OrdersProvider>().updatePayment(order.id, next);
      if (!mounted) return;
      setState(() => _order = updated);
      showAppSnack(context, context.tr('paymentUpdated'));
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final scheme = Theme.of(context).colorScheme;
    final isManager = context.watch<AuthProvider>().isManager;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorView(message: _error ?? context.tr('somethingWentWrong'), onRetry: _load),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('orderNumber', {'id': '${order.id}'}),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded), tooltip: context.tr('retry')),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _StatusHero(order: order),
            if (order.status != OrderStatus.rejected) ...[
              const SizedBox(height: 16),
              _StatusTimeline(order: order),
            ],
            const SizedBox(height: 16),
            _ActionsCard(
              order: order,
              isManager: isManager,
              busy: _busy,
              onStatus: _updateStatus,
              onTogglePayment: _togglePayment,
            ),
            const SizedBox(height: 20),
            Text(
              context.tr('orderSummary'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (final item in order.items) ...[
              _OrderItemCard(item: item, status: order.status),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
            _InfoCard(
              icon: Icons.location_on_outlined,
              title: context.tr('deliveryInfo'),
              children: [
                if (order.user != null) _InfoRow(context.tr('customer'), order.user!.fullName),
                if (order.user != null) _InfoRow(context.tr('phoneNumber'), order.user!.phone),
                _InfoRow(context.tr('deliveryAddress'), order.deliveryAddress ?? '—'),
                _InfoRow(context.tr('deliveryPhone'), order.deliveryPhone ?? '—'),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.payments_outlined, size: 20, color: scheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.tr('rentalCost'),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            formatMoney(context, order.totalAmount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('paymentMethod'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          context.tr(order.paymentMethod),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 10),
                      StatusChip.payment(context, order.paymentStatus),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusHero extends StatelessWidget {
  const _StatusHero({required this.order});

  final BorrowOrder order;

  @override
  Widget build(BuildContext context) {
    final color = orderStatusColor(order.status);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.14), color.withValues(alpha: 0.04)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(orderStatusIcon(order.status), color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orderStatusLabel(context, order.status),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
                ),
                const SizedBox(height: 3),
                Text(
                  '${context.tr('orderDate')}: ${formatDate(context, order.orderDate)}',
                  style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          StatusChip.payment(context, order.paymentStatus),
        ],
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.order});

  final BorrowOrder order;

  @override
  Widget build(BuildContext context) {
    const steps = [
      (OrderStatus.pending, 'statusPreparing'),
      (OrderStatus.approved, 'statusShipped'),
      (OrderStatus.active, 'statusReceived'),
      (OrderStatus.completed, 'statusReturned'),
    ];
    final current = order.status.step;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('orderTimeline'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 14),
          for (var index = 0; index < steps.length; index++)
            _StepRow(
              label: context.tr(steps[index].$2),
              passed: index <= current,
              isCurrent: index == current,
              isLast: index == steps.length - 1,
            ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.passed,
    required this.isCurrent,
    required this.isLast,
  });

  final String label;
  final bool passed;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = passed ? AppColors.primary : scheme.outlineVariant;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: passed ? color : scheme.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: passed
                      ? Icon(Icons.check_rounded, size: 12, color: scheme.surface)
                      : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: passed ? color.withValues(alpha: 0.5) : scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16, top: 1),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w500,
                  color: passed ? null : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionsCard extends StatelessWidget {
  const _ActionsCard({
    required this.order,
    required this.isManager,
    required this.busy,
    required this.onStatus,
    required this.onTogglePayment,
  });

  final BorrowOrder order;
  final bool isManager;
  final bool busy;
  final ValueChanged<OrderStatus> onStatus;
  final VoidCallback onTogglePayment;

  @override
  Widget build(BuildContext context) {
    final buttons = <Widget>[];

    if (isManager) {
      switch (order.status) {
        case OrderStatus.pending:
          buttons.add(OutlinedButton(
            onPressed: busy ? null : () => onStatus(OrderStatus.rejected),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            child: Text(context.tr('reject')),
          ));
          buttons.add(FilledButton(
            onPressed: busy ? null : () => onStatus(OrderStatus.approved),
            child: Text(context.tr('markShipped')),
          ));
        case OrderStatus.approved:
          buttons.add(OutlinedButton(
            onPressed: busy ? null : () => onStatus(OrderStatus.completed),
            child: Text(context.tr('markReturned')),
          ));
          buttons.add(FilledButton(
            onPressed: busy ? null : () => onStatus(OrderStatus.active),
            child: Text(context.tr('markReceived')),
          ));
        case OrderStatus.active:
          buttons.add(FilledButton(
            onPressed: busy ? null : () => onStatus(OrderStatus.completed),
            child: Text(context.tr('markReturned')),
          ));
        case OrderStatus.completed:
        case OrderStatus.rejected:
          break;
      }
    } else {
      if (order.status == OrderStatus.approved) {
        buttons.add(FilledButton.icon(
          onPressed: busy ? null : () => onStatus(OrderStatus.active),
          icon: const Icon(Icons.inventory_2_outlined, size: 18),
          label: Text(context.tr('confirmReceipt')),
        ));
      } else if (order.status == OrderStatus.active) {
        buttons.add(FilledButton.icon(
          onPressed: busy ? null : () => onStatus(OrderStatus.completed),
          icon: const Icon(Icons.assignment_turned_in_outlined, size: 18),
          label: Text(context.tr('returnBooks')),
        ));
      }
    }

    final showPaymentButton = isManager && order.status != OrderStatus.rejected;
    // The API also lets managers reject an order after it was approved.
    final showApprovedReject = isManager && order.status == OrderStatus.approved;

    if (buttons.isEmpty && !showPaymentButton && !showApprovedReject) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        if (buttons.isNotEmpty)
          Row(
            children: [
              for (var index = 0; index < buttons.length; index++) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(child: buttons[index]),
              ],
            ],
          ),
        if (showApprovedReject) ...[
          if (buttons.isNotEmpty) const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: busy ? null : () => onStatus(OrderStatus.rejected),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              child: Text(context.tr('reject')),
            ),
          ),
        ],
        if (showPaymentButton) ...[
          if (buttons.isNotEmpty) const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: busy ? null : onTogglePayment,
            icon: Icon(
              order.paymentStatus == PaymentStatus.paid ? Icons.undo_rounded : Icons.check_rounded,
              size: 18,
            ),
            label: Text(
              context.tr(
                order.paymentStatus == PaymentStatus.paid ? 'markUnpaid' : 'markPaid',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _OrderItemCard extends StatelessWidget {
  const _OrderItemCard({required this.item, required this.status});

  final OrderItem item;
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = item.daysRemaining;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.book != null)
            BookCover(book: item.book!, width: 52, height: 70, borderRadius: 10, showAuthor: false)
          else
            Container(
              width: 52,
              height: 70,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.menu_book_rounded, color: scheme.primary),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.book?.title ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '×${formatNumber(item.quantity)}',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: scheme.primary),
                      ),
                    ),
                  ],
                ),
                Text(
                  item.book?.author ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('dueOn', {'date': formatDate(context, item.dueDate)}),
                  style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
                ),
                if (item.actualReturnDate != null)
                  Text(
                    context.tr('returnedOn', {'date': formatDate(context, item.actualReturnDate)}),
                    style: const TextStyle(fontSize: 10.5, color: AppColors.success),
                  )
                else if (status == OrderStatus.active && days != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      days < 0
                          ? '${context.tr('overdue')} • ${daysLabel(context, days)}'
                          : context.tr('daysLeft', {'count': formatNumber(days)}),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: days < 0 ? AppColors.danger : (days <= 2 ? AppColors.warning : AppColors.success),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatMoney(context, item.itemTotal),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.children});

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: scheme.primary),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
