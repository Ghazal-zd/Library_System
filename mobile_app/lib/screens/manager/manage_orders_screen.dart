import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/status_helpers.dart';
import '../../l10n/app_localizations.dart';
import '../../models/borrow_order.dart';
import '../../providers/orders_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/feedback.dart';
import '../../widgets/order_card.dart';

class ManageOrdersScreen extends StatefulWidget {
  const ManageOrdersScreen({super.key});

  @override
  State<ManageOrdersScreen> createState() => _ManageOrdersScreenState();
}

class _ManageOrdersScreenState extends State<ManageOrdersScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrdersProvider>().load();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 260) {
      context.read<OrdersProvider>().load(reset: false);
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) context.read<OrdersProvider>().setQuery(value);
    });
  }

  Future<void> _changeStatus(BorrowOrder order, OrderStatus status) async {
    if (status == OrderStatus.completed || status == OrderStatus.rejected) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(context.tr('updateStatus')),
          content: Text(context.tr('confirmStatusBody')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(context.tr('confirm')),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    try {
      await context.read<OrdersProvider>().updateStatus(order.id, status);
      if (!mounted) return;
      showAppSnack(context, context.tr('statusUpdated'));
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    }
  }

  Future<void> _togglePayment(BorrowOrder order) async {
    try {
      final next = order.paymentStatus == PaymentStatus.paid ? PaymentStatus.unpaid : PaymentStatus.paid;
      await context.read<OrdersProvider>().updatePayment(order.id, next);
      if (!mounted) return;
      showAppSnack(context, context.tr('paymentUpdated'));
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('manageOrders'), style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_alt_outlined),
            tooltip: context.tr('paymentStatus'),
            onSelected: (value) => orders.setPaymentFilter(switch (value) {
              'paid' => PaymentStatus.paid,
              'unpaid' => PaymentStatus.unpaid,
              _ => null,
            }),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'all',
                child: Text(context.tr('all'), style: const TextStyle(fontSize: 13)),
              ),
              PopupMenuItem(
                value: 'paid',
                child: Text(context.tr('paid'), style: const TextStyle(fontSize: 13)),
              ),
              PopupMenuItem(
                value: 'unpaid',
                child: Text(context.tr('unpaid'), style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                _onSearch(value);
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: context.tr('customerSearchHint'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          context.read<OrdersProvider>().setQuery('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(context.tr('allStatuses'), style: const TextStyle(fontSize: 11)),
                    selected: orders.statusFilter == null,
                    onSelected: (_) => orders.setStatusFilter(null),
                  ),
                ),
                for (final status in OrderStatus.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      avatar: Icon(orderStatusIcon(status), size: 14, color: orderStatusColor(status)),
                      label: Text(orderStatusLabel(context, status), style: const TextStyle(fontSize: 11)),
                      selected: orders.statusFilter == status,
                      onSelected: (_) => orders.setStatusFilter(status),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
            child: Row(
              children: [
                Text(
                  context.tr('resultsCount', {'count': formatNumber(orders.meta.total)}),
                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const Spacer(),
                if (orders.paymentFilter != null)
                  Text(
                    context.tr(orders.paymentFilter == PaymentStatus.paid ? 'paid' : 'unpaid'),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildBody(orders)),
        ],
      ),
    );
  }

  Widget _buildBody(OrdersProvider orders) {
    if (orders.isLoading && orders.orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (orders.error != null && orders.orders.isEmpty) {
      return ErrorView(message: orders.error!, onRetry: () => orders.load());
    }

    if (orders.orders.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: context.tr('noOrdersTitle'),
        body: context.tr('noOrdersBody'),
      );
    }

    return RefreshIndicator(
      onRefresh: orders.refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        itemCount: orders.orders.length + (orders.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= orders.orders.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
            );
          }

          final order = orders.orders[index];
          return OrderCard(
            order: order,
            showCustomer: true,
            onTap: () => context.push('/order/${order.id}'),
            actions: _OrderActionsMenu(
              order: order,
              onStatus: (status) => _changeStatus(order, status),
              onTogglePayment: () => _togglePayment(order),
            ),
          );
        },
      ),
    );
  }
}

class _OrderActionsMenu extends StatelessWidget {
  const _OrderActionsMenu({
    required this.order,
    required this.onStatus,
    required this.onTogglePayment,
  });

  final BorrowOrder order;
  final ValueChanged<OrderStatus> onStatus;
  final VoidCallback onTogglePayment;

  @override
  Widget build(BuildContext context) {
    // Rejected orders expose no manager actions; avoid opening an empty menu.
    if (order.status == OrderStatus.rejected) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded, size: 18),
      padding: EdgeInsets.zero,
      onSelected: (value) {
        switch (value) {
          case 'approve':
            onStatus(OrderStatus.approved);
          case 'reject':
            onStatus(OrderStatus.rejected);
          case 'received':
            onStatus(OrderStatus.active);
          case 'returned':
            onStatus(OrderStatus.completed);
          case 'payment':
            onTogglePayment();
        }
      },
      itemBuilder: (context) => [
        if (order.status == OrderStatus.pending) ...[
          PopupMenuItem(
            value: 'approve',
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 17),
                const SizedBox(width: 8),
                Text(context.tr('markShipped')),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'reject',
            child: Row(
              children: [
                const Icon(Icons.cancel_outlined, size: 17),
                const SizedBox(width: 8),
                Text(context.tr('reject')),
              ],
            ),
          ),
        ],
        if (order.status == OrderStatus.approved) ...[
          PopupMenuItem(value: 'received', child: Text(context.tr('markReceived'))),
          PopupMenuItem(value: 'returned', child: Text(context.tr('markReturned'))),
          PopupMenuItem(
            value: 'reject',
            child: Row(
              children: [
                const Icon(Icons.cancel_outlined, size: 17, color: AppColors.danger),
                const SizedBox(width: 8),
                Text(context.tr('reject'), style: const TextStyle(color: AppColors.danger)),
              ],
            ),
          ),
        ],
        if (order.status == OrderStatus.active)
          PopupMenuItem(value: 'returned', child: Text(context.tr('markReturned'))),
        if (order.status != OrderStatus.rejected)
          PopupMenuItem(
            value: 'payment',
            child: Text(
              context.tr(order.paymentStatus == PaymentStatus.paid ? 'markUnpaid' : 'markPaid'),
            ),
          ),
      ],
    );
  }
}
