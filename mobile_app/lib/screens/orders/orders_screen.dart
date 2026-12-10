import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/status_helpers.dart';
import '../../l10n/app_localizations.dart';
import '../../models/borrow_order.dart';
import '../../providers/orders_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/order_card.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _scrollController = ScrollController();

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
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 260) {
      context.read<OrdersProvider>().load(reset: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('myOrders'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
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
                      label: Text(
                        orderStatusLabel(context, status),
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: orders.statusFilter == status,
                      onSelected: (_) => orders.setStatusFilter(status),
                    ),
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
        actionLabel: context.tr('browseBooks'),
        action: () => context.go('/search'),
      );
    }

    return RefreshIndicator(
      onRefresh: orders.refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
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
            onTap: () => context.push('/order/${order.id}'),
          );
        },
      ),
    );
  }
}
