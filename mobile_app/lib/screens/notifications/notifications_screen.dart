import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/status_helpers.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_notification.dart';
import '../../models/borrow_order.dart';
import '../../providers/notifications_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationsProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifications = context.watch<NotificationsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(context.tr('notifications'), style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
            if (notifications.unreadCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${notifications.unreadCount}',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
        actions: [
          if (notifications.items.isNotEmpty)
            TextButton(
              onPressed: notifications.unreadCount == 0
                  ? null
                  : () async {
                      await notifications.markAllRead();
                    },
              child: Text(context.tr('markAllRead'), style: const TextStyle(fontSize: 11)),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: notifications.isLoading && notifications.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : notifications.error != null && notifications.items.isEmpty
              ? ErrorView(message: notifications.error!, onRetry: notifications.load)
              : notifications.items.isEmpty
                  ? EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: context.tr('noNotificationsTitle'),
                      body: context.tr('noNotificationsBody'),
                    )
                  : RefreshIndicator(
                      onRefresh: notifications.load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        itemCount: notifications.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = notifications.items[index];
                          return _NotificationTile(
                            notification: item,
                            onTap: () => _openNotification(item),
                          );
                        },
                      ),
                    ),
    );
  }

  Future<void> _openNotification(AppNotification notification) async {
    await context.read<NotificationsProvider>().markRead(notification);
    if (!mounted) return;
    if (notification.orderId != null) {
      context.push('/order/${notification.orderId}');
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visual = _notificationVisual(context, notification.type);

    return Material(
      color: notification.isUnread ? scheme.primary.withValues(alpha: 0.045) : scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: notification.isUnread
                  ? scheme.primary.withValues(alpha: 0.18)
                  : scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(visual.icon, color: visual.color, size: 20),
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
                            visual.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                        if (notification.isUnread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.danger,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _notificationBody(context, notification),
                      style: TextStyle(fontSize: 11.5, height: 1.6, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      formatDateTime(context, notification.createdAt),
                      style: TextStyle(fontSize: 9.5, color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _notificationBody(BuildContext context, AppNotification notification) {
    final data = notification.data;

    return switch (notification.type) {
      'order_created' => '${context.tr('orderNumber', {'id': '${data['order_id'] ?? notification.orderId ?? ''}'})} • ${context.tr('newRequest')}',
      'order_status' => '${context.tr('orderNumber', {'id': '${notification.orderId ?? ''}'})} • ${orderStatusLabel(context, OrderStatus.fromApi(data['status'] as String?))}',
      'payment_status' => '${context.tr('orderNumber', {'id': '${notification.orderId ?? ''}'})} • ${context.tr(data['payment_status'] == 'paid' ? 'paid' : 'unpaid')}',
      'due_soon' || 'due_today' => '${data['book_title'] ?? ''} • ${context.tr('dueOn', {'date': '${data['due_date'] ?? ''}'})}',
      'overdue' => '${data['book_title'] ?? ''} • ${context.tr('overdue')} • ${context.tr('dueOn', {'date': '${data['due_date'] ?? ''}'})}',
      _ => notification.message,
    };
  }

  ({String title, IconData icon, Color color}) _notificationVisual(BuildContext context, String type) {
    return switch (type) {
      'order_created' => (title: context.tr('newRequest'), icon: Icons.add_shopping_cart_rounded, color: AppColors.info),
      'order_status' => (title: context.tr('orderUpdate'), icon: Icons.local_shipping_outlined, color: AppColors.primary),
      'payment_status' => (title: context.tr('paymentUpdate'), icon: Icons.payments_outlined, color: AppColors.success),
      'due_soon' || 'due_today' => (title: context.tr('dueReminder'), icon: Icons.alarm_rounded, color: AppColors.warning),
      'overdue' => (title: context.tr('overdue'), icon: Icons.alarm_off_rounded, color: AppColors.danger),
      _ => (title: context.tr('notifications'), icon: Icons.notifications_none_rounded, color: AppColors.muted),
    };
  }
}
