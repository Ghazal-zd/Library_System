class BookType {
  const BookType({required this.id, required this.name, this.booksCount});

  final int id;
  final String name;
  final int? booksCount;

  factory BookType.fromJson(Map<String, dynamic> json) {
    return BookType(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      booksCount: (json['books_count'] as num?)?.toInt(),
    );
  }
}
