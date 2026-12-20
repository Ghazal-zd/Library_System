import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/book.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/book_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/feedback.dart';
import '../../widgets/section_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogProvider>().ensureLoaded();
    });
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<CatalogProvider>().refresh(),
      context.read<NotificationsProvider>().load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final catalog = context.watch<CatalogProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final cart = context.watch<CartProvider>();
    final notifications = context.watch<NotificationsProvider>();
    final scheme = Theme.of(context).colorScheme;

    final firstName = (auth.user?.fullName ?? '').split(' ').first;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('helloName', {'name': firstName}),
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              context.tr('appTagline'),
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          const LanguageToggle(compact: true),
          IconButton(
            tooltip: context.tr('notifications'),
            onPressed: () => context.push('/notifications'),
            icon: Badge(
              isLabelVisible: notifications.unreadCount > 0,
              label: Text('${notifications.unreadCount}'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          IconButton(
            tooltip: context.tr('cart'),
            onPressed: () => context.push('/cart'),
            icon: Badge(
              isLabelVisible: cart.count > 0,
              label: Text('${cart.count}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: _SearchShortcut(onTap: () => context.go('/search')),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: _PromoBanner(onExplore: () => context.go('/search')),
              ),
            ),
            SliverToBoxAdapter(
              child: SectionHeader(
                title: context.tr('categories'),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _CategoryChip(
                      label: context.tr('all'),
                      selected: catalog.typeId == null,
                      onTap: () {
                        catalog.setType(null);
                        context.go('/search');
                      },
                    ),
                    ...catalog.types.map(
                      (type) => _CategoryChip(
                        label: type.name,
                        selected: catalog.typeId == type.id,
                        onTap: () {
                          catalog.setType(type.id);
                          context.go('/search');
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SectionHeader(
                title: context.tr('latestBooks'),
                actionLabel: context.tr('viewAll'),
                onAction: () => context.go('/search'),
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              ),
            ),
            if (catalog.isLoading && catalog.books.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (catalog.error != null && catalog.books.isEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 280,
                  child: ErrorView(
                    message: catalog.error!,
                    onRetry: () => catalog.loadBooks(reset: true),
                  ),
                ),
              )
            else if (catalog.books.isEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 280,
                  child: EmptyState(
                    icon: Icons.auto_stories_outlined,
                    title: context.tr('noBooksTitle'),
                    body: context.tr('noBooksBody'),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.60,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final book = catalog.books[index];
                      return BookCard(
                        book: book.copyWith(isFavorite: favorites.isFavorite(book)),
                        onTap: () => context.push('/book/${book.id}'),
                        onToggleFavorite: () => _toggleFavorite(book),
                      );
                    },
                    childCount: catalog.books.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(Book book) async {
    final favorites = context.read<FavoritesProvider>();
    final catalog = context.read<CatalogProvider>();

    try {
      final isNowFavorite = await favorites.toggle(book);
      catalog.setFavorite(book.id, isNowFavorite);
      if (!mounted) return;
      showAppSnack(
        context,
        context.tr(isNowFavorite ? 'addedToFavorites' : 'removedFromFavorites'),
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    }
  }
}

class _SearchShortcut extends StatelessWidget {
  const _SearchShortcut({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: scheme.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr('searchHint'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                ),
              ),
              Icon(Icons.tune_rounded, size: 18, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -14,
            top: -18,
            child: Icon(
              Icons.auto_stories_rounded,
              size: 110,
              color: AppColors.mint.withValues(alpha: 0.14),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('borrowPromptTitle'),
                style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 230,
                child: Text(
                  context.tr('borrowPromptBody'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 12, height: 1.6),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onExplore,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(140, 42),
                  backgroundColor: AppColors.secondary,
                  foregroundColor: AppColors.primaryDark,
                ),
                child: Text(context.tr('browseBooks'), style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
