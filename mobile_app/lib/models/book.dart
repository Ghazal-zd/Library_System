import 'book_type.dart';

class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.bookTypeId,
    required this.quantity,
    required this.dailyPrice,
    this.bookType,
    this.description,
    this.isFavorite = false,
  });

  final int id;
  final String title;
  final String author;
  final int bookTypeId;
  final int quantity;
  final double dailyPrice;
  final BookType? bookType;
  final String? description;
  final bool isFavorite;

  bool get isAvailable => quantity > 0;
  bool get isLowStock => quantity > 0 && quantity <= 2;

  String get categoryName => bookType?.name ?? '';

  factory Book.fromJson(Map<String, dynamic> json) {
    final type = json['book_type'];
    return Book(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      bookTypeId: (json['book_type_id'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      dailyPrice: (json['daily_price'] as num?)?.toDouble() ?? 0,
      bookType: type is Map<String, dynamic> ? BookType.fromJson(type) : null,
      description: json['description'] as String?,
      isFavorite: json['is_favorite'] == true,
    );
  }

  Book copyWith({
    int? quantity,
    bool? isFavorite,
    BookType? bookType,
    String? title,
    String? author,
    int? bookTypeId,
    double? dailyPrice,
    String? description,
  }) {
    return Book(
      id: id,
      title: title ?? this.title,
      author: author ?? this.author,
      bookTypeId: bookTypeId ?? this.bookTypeId,
      quantity: quantity ?? this.quantity,
      dailyPrice: dailyPrice ?? this.dailyPrice,
      bookType: bookType ?? this.bookType,
      description: description ?? this.description,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
