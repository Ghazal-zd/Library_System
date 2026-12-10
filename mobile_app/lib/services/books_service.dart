import '../core/network/api_client.dart';
import '../models/book.dart';
import '../models/book_type.dart';
import '../models/page_meta.dart';

class BooksService {
  BooksService(this._client);

  final ApiClient _client;

  Future<List<BookType>> fetchTypes() async {
    final json = await _client.get('/book-types');
    final data = (json['data'] as List?) ?? const [];
    return data.whereType<Map<String, dynamic>>().map(BookType.fromJson).toList();
  }

  Future<Paginated<Book>> fetchBooks({
    String? search,
    int? typeId,
    String? sort,
    int page = 1,
    int perPage = 12,
    bool inStock = false,
  }) async {
    final json = await _client.get('/books', query: {
      'search': search,
      'book_type_id': typeId,
      'sort': sort,
      'page': page,
      'per_page': perPage,
      'in_stock': inStock ? 1 : null,
    });

    final data = (json['data'] as List?) ?? const [];
    return Paginated<Book>(
      items: data.whereType<Map<String, dynamic>>().map(Book.fromJson).toList(),
      meta: PageMeta.fromJson(json['meta'] as Map<String, dynamic>?),
    );
  }

  Future<Book> fetchBook(int id) async {
    final json = await _client.get('/books/$id');
    return Book.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<Book> createBook(Map<String, dynamic> payload) async {
    final json = await _client.post('/books', body: payload);
    return Book.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<Book> updateBook(int id, Map<String, dynamic> payload) async {
    final json = await _client.put('/books/$id', body: payload);
    return Book.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteBook(int id) async {
    await _client.delete('/books/$id');
  }
}
