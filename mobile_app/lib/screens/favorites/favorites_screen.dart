import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/book.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/book_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/feedback.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FavoritesProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('navFavorites'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _buildBody(favorites),
    );
  }

  Widget _buildBody(FavoritesProvider favorites) {
    if (favorites.isLoading && favorites.books.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (favorites.error != null && favorites.books.isEmpty) {
      return ErrorView(
        message: favorites.error!,
        onRetry: () => favorites.load(force: true),
      );
    }

    if (favorites.books.isEmpty) {
      return EmptyState(
        icon: Icons.favorite_border_rounded,
        title: context.tr('noResultsTitle'),
        body: context.tr('favoritesEmptyBody'),
        actionLabel: context.tr('browseBooks'),
        action: () => context.go('/search'),
      );
    }

    return RefreshIndicator(
      onRefresh: () => favorites.load(force: true),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.60,
        ),
        itemCount: favorites.books.length,
        itemBuilder: (context, index) {
          final book = favorites.books[index];
          return BookCard(
            book: book.copyWith(isFavorite: true),
            onTap: () => context.push('/book/${book.id}'),
            onToggleFavorite: () => _removeFavorite(book),
          );
        },
      ),
    );
  }

  Future<void> _removeFavorite(Book book) async {
    final favorites = context.read<FavoritesProvider>();
    final catalog = context.read<CatalogProvider>();

    try {
      final isNowFavorite = await favorites.toggle(book);
      catalog.setFavorite(book.id, isNowFavorite);
      if (!mounted) return;
      showAppSnack(context, context.tr('removedFromFavorites'));
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    }
  }
}
