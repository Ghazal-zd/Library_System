import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/admin_books_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/orders_provider.dart';
import '../theme/app_theme.dart';

/// Asks the user to confirm signing out, then clears every session-scoped
/// provider so the next account never sees the previous user's data.
///
/// Shared by the profile screen and the wide-screen sidebar so both entry
/// points behave the same way.
Future<void> confirmLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(context.tr('logoutConfirmTitle')),
      content: Text(context.tr('logoutConfirmBody')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          child: Text(context.tr('logout')),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  await clearSession(context);
}

Future<void> clearSession(BuildContext context) async {
  context.read<FavoritesProvider>().clear();
  context.read<CartProvider>().clear();
  context.read<OrdersProvider>().reset();
  context.read<NotificationsProvider>().reset();
  context.read<CatalogProvider>().resetSession();
  context.read<AdminBooksProvider>().reset();
  await context.read<AuthProvider>().logout();
}
