import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/book_type.dart';
import '../models/page_meta.dart';
import '../services/books_service.dart';

class CatalogProvider extends ChangeNotifier {
  CatalogProvider(this._service);

  final BooksService _service;

  List<BookType> _types = [];
  List<Book> _books = [];
  PageMeta _meta = const PageMeta();

  bool _loading = false;
  bool _loadingMore = false;
  bool _initialized = false;
  String? _error;

  String _query = '';
  int? _typeId;
  String _sort = 'latest';
  bool _inStockOnly = false;

  List<BookType> get types => _types;
  List<Book> get books => _books;
  PageMeta get meta => _meta;
  bool get isLoading => _loading;
  bool get isLoadingMore => _loadingMore;
  String? get error => _error;

  String get query => _query;
  int? get typeId => _typeId;
  String get sort => _sort;
  bool get inStockOnly => _inStockOnly;

  bool get hasMore => _meta.hasMore;

  Future<void> ensureLoaded() async {
    if (_initialized) return;  /// if they are already loaded, do nothing

    /// if they're not loaded, load them now
    _initialized = true;
    await Future.wait([loadTypes(), loadBooks(reset: true)]);
  }

  Future<void> loadTypes() async {
    try {
      /// load book types
      _types = await _service.fetchTypes();
      notifyListeners();
    } catch (_) {
      /// Categories are non critical; the catalogue still loads.
    }
  }

  Future<void> loadBooks({bool reset = false}) async {
    if (reset) {
      if (_loading) return;
      _loading = true;
      _error = null;
      notifyListeners();
    } else {
      if (_loading || _loadingMore || !hasMore) return;
      _loadingMore = true;
      notifyListeners();
    }

    final page = reset ? 1 : _meta.currentPage + 1;

    try {
      final result = await _service.fetchBooks(
        search: _query,
        typeId: _typeId,
        sort: _sort,
        page: page,
        inStock: _inStockOnly,
      );

      _books = reset ? result.items : [..._books, ...result.items];
      _meta = result.meta;
      _error = null;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => loadBooks(reset: true);

  Future<void> setQuery(String value) async {
    if (_query == value.trim()) return;
    _query = value.trim();
    await loadBooks(reset: true);
  }

  Future<void> setType(int? id) async {
    if (_typeId == id) return;
    _typeId = id;
    await loadBooks(reset: true);
  }

  Future<void> setSort(String value) async {
    if (_sort == value) return;
    _sort = value;
    await loadBooks(reset: true);
  }

  /// show books that are in stock only (available=true)
  Future<void> toggleInStock() async {
    _inStockOnly = !_inStockOnly;
    await loadBooks(reset: true);
  }

  Future<void> clearFilters() async {
    _query = '';
    _typeId = null;
    _sort = 'latest';
    _inStockOnly = false;
    await loadBooks(reset: true);
  }

  /// Keeps local cards in sync after a favourite toggle elsewhere.
  void setFavorite(int bookId, bool value) {
    var changed = false;
    _books = _books.map((book) {
      if (book.id != bookId) return book;
      changed = true;
      return book.copyWith(isFavorite: value);
    }).toList();
    if (changed) notifyListeners();
  }

  void applyBookUpdate(Book updated) {
    _books = _books.map((book) => book.id == updated.id ? updated : book).toList();
    notifyListeners();
  }

  void resetSession() {
    _books = [];
    _types = [];
    _meta = const PageMeta();
    _error = null;
    _query = '';
    _typeId = null;
    _sort = 'latest';
    _inStockOnly = false;
    _initialized = false;
    notifyListeners();
  }
}
