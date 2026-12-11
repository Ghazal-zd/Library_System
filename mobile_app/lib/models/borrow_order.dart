import 'book.dart';
import 'app_user.dart';

enum OrderStatus {
  pending,
  approved,
  rejected,
  active,
  completed;

  static OrderStatus fromApi(String? value) {
    return OrderStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => OrderStatus.pending,
    );
  }

  String get apiValue => name;

  /// Used by status chips and timelines.
  bool get isFinal => this == rejected || this == completed;

  int get step => switch (this) {
        OrderStatus.pending => 0,
        OrderStatus.approved => 1,
        OrderStatus.active => 2,
        OrderStatus.completed => 3,
        OrderStatus.rejected => -1,
      };
}

enum PaymentStatus {
  unpaid,
  paid;

  static PaymentStatus fromApi(String? value) {
    return value == 'paid' ? PaymentStatus.paid : PaymentStatus.unpaid;
  }
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.bookId,
    required this.quantity,
    required this.dailyPrice,
    required this.itemTotal,
    this.book,
    this.borrowDate,
    this.dueDate,
    this.actualReturnDate,
    this.daysRemaining,
  });

  final int id;
  final int bookId;
  final Book? book;
  final int quantity;
  final DateTime? borrowDate;
  final DateTime? dueDate;
  final DateTime? actualReturnDate;
  final double dailyPrice;
  final double itemTotal;
  final int? daysRemaining;

  bool get isOverdue => (daysRemaining ?? 1) < 0 && actualReturnDate == null;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final book = json['book'];
    return OrderItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      bookId: (json['book_id'] as num?)?.toInt() ?? 0,
      book: book is Map<String, dynamic> ? Book.fromJson(book) : null,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      borrowDate: _parseDate(json['borrow_date']),
      dueDate: _parseDate(json['due_date']),
      actualReturnDate: _parseDate(json['actual_return_date']),
      dailyPrice: (json['daily_price'] as num?)?.toDouble() ?? 0,
      itemTotal: (json['item_total'] as num?)?.toDouble() ?? 0,
      daysRemaining: (json['days_remaining'] as num?)?.toInt(),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}

class BorrowOrder {
  const BorrowOrder({
    required this.id,
    required this.userId,
    required this.status,
    required this.paymentStatus,
    required this.orderDate,
    required this.totalAmount,
    this.paymentMethod = 'cash',
    this.deliveryAddress,
    this.deliveryPhone,
    this.items = const [],
    this.itemsCount = 0,
    this.user,
  });

  final int id;
  final int userId;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final String paymentMethod;
  final DateTime orderDate;
  final double totalAmount;
  final String? deliveryAddress;
  final String? deliveryPhone;
  final List<OrderItem> items;
  final int itemsCount;
  final AppUser? user;

  bool get isPending => status == OrderStatus.pending;
  bool get isRejected => status == OrderStatus.rejected;

  int get totalCopies => items.fold(0, (sum, item) => sum + item.quantity);

  factory BorrowOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map<String, dynamic>>().map(OrderItem.fromJson).toList()
        : <OrderItem>[];

    return BorrowOrder(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      status: OrderStatus.fromApi(json['status'] as String?),
      paymentStatus: PaymentStatus.fromApi(json['payment_status'] as String?),
      paymentMethod: json['payment_method'] as String? ?? 'cash',
      orderDate: DateTime.tryParse(json['order_date'] as String? ?? '') ?? DateTime.now(),
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      deliveryAddress: json['delivery_address'] as String?,
      deliveryPhone: json['delivery_phone'] as String?,
      items: items,
      itemsCount: (json['items_count'] as num?)?.toInt() ?? items.length,
      user: json['user'] is Map<String, dynamic>
          ? AppUser.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }
}
