import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../services/orders_service.dart';

class CartLine {
  const CartLine({required this.book, required this.quantity, required this.dueDate});

  final Book book;
  final int quantity;
  final DateTime dueDate;

  int get days {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return math.max(1, end.difference(start).inDays + 1);
  }

  double get total => book.dailyPrice * quantity * days;

  CartLine copyWith({int? quantity, DateTime? dueDate}) {
    return CartLine(
      book: book,
      quantity: quantity ?? this.quantity,
      dueDate: dueDate ?? this.dueDate,
    );
  }
}

class CartProvider extends ChangeNotifier {
  final Map<int, CartLine> _lines = {};

  List<CartLine> get lines => _lines.values.toList();

  bool get isEmpty => _lines.isEmpty;

  bool get isNotEmpty => _lines.isNotEmpty;

  int get count => _lines.values.fold(0, (sum, line) => sum + line.quantity);

  double get estimatedTotal => _lines.values.fold(0, (sum, line) => sum + line.total);

  int get estimatedDays => _lines.values.fold(1, (max, line) => math.max(max, line.days));

  CartLine? lineFor(int bookId) => _lines[bookId];

  void add(Book book, {int quantity = 1, DateTime? dueDate}) {
    if (!book.isAvailable) return;

    final existing = _lines[book.id];
    final desired = (existing?.quantity ?? 0) + quantity;
    final capped = math.min(math.max(1, desired), math.min(book.quantity, 20));
    final date = dueDate ?? existing?.dueDate ?? _defaultDueDate();

    _lines[book.id] = CartLine(book: book, quantity: capped, dueDate: date);
    notifyListeners();
  }

  void updateQuantity(int bookId, int quantity) {
    final existing = _lines[bookId];
    if (existing == null) return;
    final capped = math.min(math.max(1, quantity), math.min(existing.book.quantity, 20));
    _lines[bookId] = existing.copyWith(quantity: capped);
    notifyListeners();
  }

  void updateDueDate(int bookId, DateTime date) {
    final existing = _lines[bookId];
    if (existing == null) return;
    _lines[bookId] = existing.copyWith(dueDate: date);
    notifyListeners();
  }

  void remove(int bookId) {
    _lines.remove(bookId);
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }

  List<OrderDraftItem> toDraftItems() {
    return lines
        .map((line) => OrderDraftItem(
              bookId: line.book.id,
              quantity: line.quantity,
              dueDate: line.dueDate,
            ))
        .toList();
  }

  DateTime _defaultDueDate() => DateTime.now().add(const Duration(days: 6));
}
