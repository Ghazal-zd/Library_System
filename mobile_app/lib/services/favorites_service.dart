import '../core/network/api_client.dart';
import '../models/book.dart';

class FavoritesService {
  FavoritesService(this._client);

  final ApiClient _client;

  Future<List<Book>> fetchFavorites() async {
    final json = await _client.get('/favorites');
    final data = (json['data'] as List?) ?? const [];
    return data.whereType<Map<String, dynamic>>().map(Book.fromJson).toList();
  }

  Future<void> addFavorite(int bookId) async {
    await _client.post('/favorites', body: {'book_id': bookId});
  }

  Future<void> removeFavorite(int bookId) async {
    await _client.delete('/favorites/$bookId');
  }
}
