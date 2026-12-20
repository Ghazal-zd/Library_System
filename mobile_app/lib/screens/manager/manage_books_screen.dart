import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_localizations.dart';
import '../../models/book.dart';
import '../../providers/admin_books_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/book_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/feedback.dart';

class ManageBooksScreen extends StatefulWidget {
  const ManageBooksScreen({super.key});

  @override
  State<ManageBooksScreen> createState() => _ManageBooksScreenState();
}

class _ManageBooksScreenState extends State<ManageBooksScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminBooksProvider>().load();
      if (context.read<CatalogProvider>().types.isEmpty) {
        context.read<CatalogProvider>().loadTypes();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      context.read<AdminBooksProvider>().load(reset: false);
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 380), () {
      if (mounted) context.read<AdminBooksProvider>().search(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminBooksProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('manageBooks'), style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: context.tr('addBook'),
            onPressed: () => context.push('/manager/books/form'),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/manager/books/form'),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('addBook')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                _onSearch(value);
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: context.tr('searchBooksAdmin'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          context.read<AdminBooksProvider>().search('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                Text(
                  context.tr('resultsCount', {'count': formatNumber(admin.meta.total)}),
                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(admin)),
        ],
      ),
    );
  }

  Widget _buildBody(AdminBooksProvider admin) {
    if (admin.isLoading && admin.books.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (admin.error != null && admin.books.isEmpty) {
      return ErrorView(message: admin.error!, onRetry: () => admin.load());
    }

    if (admin.books.isEmpty) {
      return EmptyState(
        icon: Icons.library_books_outlined,
        title: context.tr('noBooksTitle'),
        body: context.tr('noBooksBody'),
        actionLabel: context.tr('addBook'),
        action: () => context.push('/manager/books/form'),
      );
    }

    return RefreshIndicator(
      onRefresh: admin.refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 90),
        itemCount: admin.books.length + (admin.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          if (index >= admin.books.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
            );
          }

          final book = admin.books[index];
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: BookListTile(
              book: book,
              subtitle: book.categoryName,
              onTap: () => context.push('/manager/books/form?id=${book.id}'),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, size: 19),
                onSelected: (value) {
                  if (value == 'edit') {
                    context.push('/manager/books/form?id=${book.id}');
                  } else if (value == 'delete') {
                    _confirmDelete(book);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined, size: 17),
                        const SizedBox(width: 8),
                        Text(context.tr('edit')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.danger),
                        const SizedBox(width: 8),
                        Text(context.tr('delete'), style: const TextStyle(color: AppColors.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('deleteBookTitle')),
        content: Text(context.tr('deleteBookBody', {'title': book.title})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(context.tr('cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await context.read<AdminBooksProvider>().delete(book);
      if (!mounted) return;
      showAppSnack(context, context.tr('bookDeleted'));
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, error.toString(), isError: true);
    }
  }
}
