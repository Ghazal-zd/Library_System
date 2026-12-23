import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/page_meta.dart';
import '../services/books_service.dart';

class AdminBooksProvider extends ChangeNotifier {
  AdminBooksProvider(this._service);
  final BooksService _service;

  List<Book> _books = [];
  PageMeta _meta = const PageMeta();
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  String _query = '';

  List<Book> get books => _books;
  PageMeta get meta => _meta;
  bool get isLoading => _loading;
  bool get isLoadingMore => _loadingMore;
  String? get error => _error;
  String get query => _query;
  bool get hasMore => _meta.hasMore;

  Future<void> load({bool reset = true}) async {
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
        page: page,
        perPage: 15,
        sort: 'latest',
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

  Future<void> refresh() => load(reset: true);

  Future<void> search(String value) async {
    if (_query == value.trim()) return;

    _query = value.trim();
    await load(reset: true);
  }

  Future<Book> save({
    int? bookId,
    required Map<String, dynamic> payload,
  }) async {
    final book = bookId == null
        ? await _service.createBook(payload)
        : await _service.updateBook(bookId, payload);

    if (bookId == null) {
      _books = [book, ..._books];
      _meta = PageMeta(
        currentPage: _meta.currentPage,
        lastPage: _meta.lastPage,
        perPage: _meta.perPage,
        total: _meta.total + 1,
      );
    } else {
      _books = _books.map((item) => item.id == book.id ? book : item).toList();
    }

    notifyListeners();
    return book;
  }

  Future<void> delete(Book book) async {
    await _service.deleteBook(book.id);
    _books = _books.where((item) => item.id != book.id).toList();
    _meta = PageMeta(
      currentPage: _meta.currentPage,
      lastPage: _meta.lastPage,
      perPage: _meta.perPage,
      total: (_meta.total - 1).clamp(0, 1 << 30), // clamp for validation purposes
    );
    notifyListeners();
  }

  void reset() {
    _books = [];
    _meta = const PageMeta();
    _query = '';
    _error = null;
    notifyListeners();
  }
}
