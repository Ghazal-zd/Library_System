import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/book.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/book_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/feedback.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final catalog = context.read<CatalogProvider>();
    _controller.text = catalog.query;
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await catalog.ensureLoaded();
      if (mounted) await catalog.loadBooks(reset: true);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 280) {
      context.read<CatalogProvider>().loadBooks(reset: false);
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      context.read<CatalogProvider>().setQuery(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final favorites = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('navSearch'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _controller,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => context.read<CatalogProvider>().setQuery(value),
              decoration: InputDecoration(
                hintText: context.tr('searchHint'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _controller.clear();
                          context.read<CatalogProvider>().setQuery('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(context.tr('all'), style: const TextStyle(fontSize: 12)),
                    selected: catalog.typeId == null,
                    onSelected: (_) => catalog.setType(null),
                  ),
                ),
                ...catalog.types.map(
                  (type) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(type.name, style: const TextStyle(fontSize: 12)),
                      selected: catalog.typeId == type.id,
                      onSelected: (_) => catalog.setType(type.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(
              children: [
                FilterChip(
                  label: Text(context.tr('inStockOnly'), style: const TextStyle(fontSize: 11)),
                  selected: catalog.inStockOnly,
                  onSelected: (_) => catalog.toggleInStock(),
                  avatar: const Icon(Icons.inventory_2_outlined, size: 15),
                ),
                const Spacer(),
                _SortButton(
                  current: catalog.sort,
                  onSelected: (value) => catalog.setSort(value),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
            child: Row(
              children: [
                Text(
                  context.tr('resultsCount', {'count': '${catalog.meta.total}'}),
                  style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const Spacer(),
                if (catalog.typeId != null || catalog.query.isNotEmpty || catalog.inStockOnly)
                  TextButton(
                    onPressed: () {
                      _controller.clear();
                      catalog.clearFilters();
                      setState(() {});
                    },
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: Text(context.tr('clearFilters'), style: const TextStyle(fontSize: 11)),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildResults(catalog, favorites)),
        ],
      ),
    );
  }

  Widget _buildResults(CatalogProvider catalog, FavoritesProvider favorites) {
    if (catalog.isLoading && catalog.books.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (catalog.error != null && catalog.books.isEmpty) {
      return ErrorView(message: catalog.error!, onRetry: () => catalog.loadBooks(reset: true));
    }

    if (catalog.books.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: context.tr('noResultsTitle'),
        body: context.tr('noResultsBody'),
        actionLabel: context.tr('clearFilters'),
        action: () {
          _controller.clear();
          catalog.clearFilters();
          setState(() {});
        },
      );
    }

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.60,
      ),
      itemCount: catalog.books.length + (catalog.isLoadingMore ? 2 : 0),
      itemBuilder: (context, index) {
        if (index >= catalog.books.length) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2.5));
        }
        final book = catalog.books[index];
        return BookCard(
          book: book.copyWith(isFavorite: favorites.isFavorite(book)),
          onTap: () => context.push('/book/${book.id}'),
          onToggleFavorite: () => _toggleFavorite(book),
        );
      },
    );
  }

  Future<void> _toggleFavorite(Book book) async {
    final favorites = context.read<FavoritesProvider>();
    try {
      final isNowFavorite = await favorites.toggle(book);
      if (!mounted) return;
      context.read<CatalogProvider>().setFavorite(book.id, isNowFavorite);
      showAppSnack(context, context.tr(isNowFavorite ? 'addedToFavorites' : 'removedFromFavorites'));
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    }
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.current, required this.onSelected});

  final String current;
  final ValueChanged<String> onSelected;

  String _sortLabel(BuildContext context, String value) {
    return switch (value) {
      'title' => context.tr('sortTitle'),
      'price_asc' => context.tr('sortPriceAsc'),
      'price_desc' => context.tr('sortPriceDesc'),
      _ => context.tr('sortLatest'),
    };
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: context.tr('sortBy'),
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final value in ['latest', 'title', 'price_asc', 'price_desc'])
          PopupMenuItem(
            value: value,
            child: Row(
              children: [
                Icon(
                  value == current ? Icons.check_rounded : Icons.sort_rounded,
                  size: 17,
                  color: value == current ? AppColors.primary : null,
                ),
                const SizedBox(width: 8),
                Text(_sortLabel(context, value), style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.swap_vert_rounded, size: 16),
            const SizedBox(width: 4),
            Text(_sortLabel(context, current), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
