import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/notifications_provider.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    final notifications = context.read<NotificationsProvider>();

    await Future.wait([
      context.read<CatalogProvider>().loadTypes(),
      notifications.load(),
    ]);

    if (!mounted) return;

    if (!auth.isManager) {
      await context.read<FavoritesProvider>().load();
      if (mounted) {
        await context.read<CatalogProvider>().ensureLoaded();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final isManager = auth.isManager;

    final destinations = isManager
        ? _managerDestinations(context)
        : _borrowerDestinations(context, favorites.count);

    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: (index) {
          widget.navigationShell.goBranch(
            index,
            initialLocation: index == widget.navigationShell.currentIndex,
          );
        },
        destinations: destinations,
      ),
    );
  }

  List<NavigationDestination> _borrowerDestinations(BuildContext context, int favoritesCount) {
    return [
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home_rounded),
        label: context.tr('navHome'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.search_outlined),
        selectedIcon: const Icon(Icons.search_rounded),
        label: context.tr('navSearch'),
      ),
      NavigationDestination(
        icon: _MaybeBadge(
          count: favoritesCount,
          child: const Icon(Icons.favorite_border_rounded),
        ),
        selectedIcon: _MaybeBadge(
          count: favoritesCount,
          child: const Icon(Icons.favorite_rounded),
        ),
        label: context.tr('navFavorites'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.receipt_long_outlined),
        selectedIcon: const Icon(Icons.receipt_long_rounded),
        label: context.tr('navOrders'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline_rounded),
        selectedIcon: const Icon(Icons.person_rounded),
        label: context.tr('navProfile'),
      ),
    ];
  }

  List<NavigationDestination> _managerDestinations(BuildContext context) {
    return [
      NavigationDestination(
        icon: const Icon(Icons.space_dashboard_outlined),
        selectedIcon: const Icon(Icons.space_dashboard_rounded),
        label: context.tr('navDashboard'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.library_books_outlined),
        selectedIcon: const Icon(Icons.library_books_rounded),
        label: context.tr('navBooks'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.receipt_long_outlined),
        selectedIcon: const Icon(Icons.receipt_long_rounded),
        label: context.tr('navOrders'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.insights_outlined),
        selectedIcon: const Icon(Icons.insights_rounded),
        label: context.tr('navReports'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline_rounded),
        selectedIcon: const Icon(Icons.person_rounded),
        label: context.tr('navProfile'),
      ),
    ];
  }
}

class _MaybeBadge extends StatelessWidget {
  const _MaybeBadge({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    return Badge.count(count: count, child: child);
  }
}
