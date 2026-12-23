import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../services/favorites_service.dart';

class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider(this._service);

  final FavoritesService _service;

  final Map<int, Book> _books = {};
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<Book> get books => _books.values.toList();

  bool get isLoading => _loading;
  bool get isLoaded => _loaded;
  String? get error => _error;
  int get count => _books.length;

  bool isFavorite(Book book) => _books.containsKey(book.id);

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_loaded && !force) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final items = await _service.fetchFavorites();
      _books
        ..clear()
        ..addEntries(items.map((book) => MapEntry(book.id, book)));
      _loaded = true;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Returns true when the book is now a favourite.
  Future<bool> toggle(Book book) async {
    final wasFavorite = _books.containsKey(book.id);

    if (wasFavorite) {
      _books.remove(book.id);
      notifyListeners();
      try {
        /// here removing a book from the favorite
        await _service.remove(book.id);
        return false;
      } catch (error) {
        _books[book.id] = book;
        _error = error.toString();
        notifyListeners();
        rethrow;
      }
    }

    _books[book.id] = book.copyWith(isFavorite: true);
    notifyListeners();
    try {
      /// here adding a book to the favorite
      await _service.add(book.id);
      return true;
    } catch (error) {
      _books.remove(book.id);
      _error = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  void clear() {
    _books.clear();
    _loaded = false;
    _error = null;
    notifyListeners();
  }
}
