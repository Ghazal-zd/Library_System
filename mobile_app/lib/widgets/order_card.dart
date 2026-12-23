import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/status_helpers.dart';
import '../l10n/app_localizations.dart';
import '../models/borrow_order.dart';
import 'book_cover.dart';

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.showCustomer = false,
    this.actions,
  });

  final BorrowOrder order;
  final VoidCallback onTap;
  final bool showCustomer;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final firstItem = order.items.isNotEmpty ? order.items.first : null;
    final extraItems = order.items.length - 1;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('orderNumber', {'id': '${order.id}'}),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                  ),
                  StatusChip.order(context, order.status),
                  if (actions != null) ...[
                    const SizedBox(width: 2),
                    actions!,
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 12, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 5),
                  Text(
                    formatDate(context, order.orderDate),
                    style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(width: 10),
                  Icon(Icons.inventory_2_outlined, size: 12, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 5),
                  Text(
                    context.tr('itemsCount', {'count': formatNumber(order.totalCopies)}),
                    style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
              if (showCustomer && order.user != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.person_outline_rounded, size: 14, color: scheme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${order.user!.fullName} • ${order.user!.phone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: scheme.primary, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              if (firstItem != null)
                Row(
                  children: [
                    if (firstItem.book != null)
                      BookCover(book: firstItem.book!, width: 38, height: 50, borderRadius: 8, showAuthor: false)
                    else
                      Container(
                        width: 38,
                        height: 50,
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.menu_book_rounded, size: 18, color: scheme.primary),
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            firstItem.book?.title ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                          ),
                          Text(
                            [
                              if (firstItem.dueDate != null)
                                context.tr('dueOn', {'date': formatShortDate(context, firstItem.dueDate)}),
                              if (extraItems > 0) '+$extraItems',
                            ].join('  •  '),
                            style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatMoney(context, order.totalAmount),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary),
                        ),
                        const SizedBox(height: 5),
                        StatusChip.payment(context, order.paymentStatus),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  Text(
                    context.tr('orderDetails'),
                    style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
