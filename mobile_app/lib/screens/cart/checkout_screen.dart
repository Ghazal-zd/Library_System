import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/orders_provider.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/feedback.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  String _paymentMethod = 'cash';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _phoneController.text = user.phone;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final cart = context.read<CartProvider>();
    if (cart.isEmpty) return;

    setState(() => _submitting = true);

    try {
      final order = await context.read<OrdersProvider>().createOrder(
            items: cart.toDraftItems(),
            address: _addressController.text.trim(),
            phone: _phoneController.text.trim(),
            paymentMethod: _paymentMethod,
          );

      if (!mounted) return;
      cart.clear();
      setState(() => _submitting = false);
      await _showSuccess(order.id);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnack(context, error.toString(), isError: true);
    }
  }

  Future<void> _showSuccess(int orderId) async {
    final goToOrders = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, size: 34, color: AppColors.success),
          ),
          title: Text(context.tr('orderPlacedTitle'), textAlign: TextAlign.center),
          content: Text(
            context.tr('orderPlacedBody'),
            textAlign: TextAlign.center,
            style: const TextStyle(height: 1.6),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.tr('continueShopping')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
              child: Text(context.tr('viewOrders')),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    context.go(goToOrders == true ? '/orders' : '/home');
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final scheme = Theme.of(context).colorScheme;

    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: context.tr('cartEmptyTitle'),
          body: context.tr('cartEmptyBody'),
          actionLabel: context.tr('browseBooks'),
          action: () => context.go('/search'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('checkout'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              context.tr('deliveryInfo'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.tr('address'),
                hintText: context.tr('addressHint'),
                prefixIcon: const Icon(Icons.location_on_outlined),
              ),
              validator: (value) {
                if ((value ?? '').trim().length < 5) return context.tr('fieldRequired');
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: context.tr('phoneNumber'),
                prefixIcon: const Icon(Icons.phone_iphone_rounded),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return context.tr('fieldRequired');
                if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(text)) return context.tr('invalidPhone');
                return null;
              },
            ),
            const SizedBox(height: 22),
            Text(
              context.tr('paymentMethod'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            _PaymentOption(
              icon: Icons.payments_outlined,
              label: context.tr('cash'),
              value: 'cash',
              selected: _paymentMethod == 'cash',
              onTap: () => setState(() => _paymentMethod = 'cash'),
            ),
            const SizedBox(height: 10),
            _PaymentOption(
              icon: Icons.credit_card_outlined,
              label: context.tr('card'),
              value: 'card',
              selected: _paymentMethod == 'card',
              onTap: () => setState(() => _paymentMethod = 'card'),
            ),
            const SizedBox(height: 10),
            _PaymentOption(
              icon: Icons.account_balance_outlined,
              label: context.tr('transfer'),
              value: 'transfer',
              selected: _paymentMethod == 'transfer',
              onTap: () => setState(() => _paymentMethod = 'transfer'),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 15, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr('paymentNote'),
                    style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant, height: 1.6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              context.tr('orderSummary'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Column(
                children: [
                  for (final line in cart.lines) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          BookCover(book: line.book, width: 38, height: 52, borderRadius: 8, showAuthor: false),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  line.book.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                                ),
                                Text(
                                  '${formatNumber(line.quantity)} × ${context.tr('rentalDays', {'count': formatNumber(line.days)})}',
                                  style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatMoney(context, line.total),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Divider(height: 20),
                  Row(
                    children: [
                      Text(
                        context.tr('total'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      const Spacer(),
                      Text(
                        formatMoney(context, cart.estimatedTotal),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 19),
              label: Text(_submitting ? context.tr('placingOrder') : context.tr('placeOrder')),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.icon,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: selected ? scheme.primary.withValues(alpha: 0.06) : scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant.withValues(alpha: 0.6),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 21, color: selected ? scheme.primary : scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? scheme.primary : scheme.outlineVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
