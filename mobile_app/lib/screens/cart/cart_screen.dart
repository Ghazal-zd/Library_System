import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/quantity_stepper.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('cart'), style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (cart.isNotEmpty)
            IconButton(
              tooltip: context.tr('clearCart'),
              onPressed: () => _confirmClear(context, cart),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: context.tr('cartEmptyTitle'),
              body: context.tr('cartEmptyBody'),
              actionLabel: context.tr('browseBooks'),
              action: () => context.go('/search'),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: cart.lines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final line = cart.lines[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BookCover(book: line.book, width: 62, height: 84, borderRadius: 12, showAuthor: false),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      line.book.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => cart.remove(line.book.id),
                                    child: Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: Icon(Icons.close_rounded, size: 17, color: scheme.onSurfaceVariant),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                line.book.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  ActionChip(
                                    avatar: const Icon(Icons.event_outlined, size: 14),
                                    label: Text(
                                      formatShortDate(context, line.dueDate),
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                    onPressed: () => _pickDueDate(context, cart, line),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  QuantityStepper(
                                    value: line.quantity,
                                    min: 1,
                                    max: line.book.quantity < 20 ? line.book.quantity : 20,
                                    compact: true,
                                    onChanged: (value) => cart.updateQuantity(line.book.id, value),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    '${formatNumber(line.days)} × ${formatMoney(context, line.book.dailyPrice)}',
                                    style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                                  ),
                                  const Spacer(),
                                  Text(
                                    formatMoney(context, line.total),
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(context.tr('estimatedTotal'), style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                          Text(
                            formatMoney(context, cart.estimatedTotal),
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () => context.push('/checkout'),
                      style: FilledButton.styleFrom(minimumSize: const Size(160, 50)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(context.tr('checkout')),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _pickDueDate(BuildContext context, CartProvider cart, CartLine line) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: line.dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );

    if (picked != null) {
      cart.updateDueDate(line.book.id, picked);
    }
  }

  Future<void> _confirmClear(BuildContext context, CartProvider cart) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('clearCart')),
        content: Text(context.tr('cartEmptyBody')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.tr('confirm'))),
        ],
      ),
    );

    if (confirmed == true) {
      cart.clear();
    }
  }
}
