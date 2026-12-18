import '../core/network/api_client.dart';
import '../models/borrow_order.dart';
import '../models/page_meta.dart';

class OrderDraftItem {
  const OrderDraftItem({
    required this.bookId,
    required this.quantity,
    required this.dueDate,
  });

  final int bookId;
  final int quantity;
  final DateTime dueDate;

  Map<String, dynamic> toJson() => {
        'book_id': bookId,
        'quantity': quantity,
        'due_date': _formatDateOnly(dueDate),
      };

  static String _formatDateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

class OrdersService {
  OrdersService(this._client);

  final ApiClient _client;

  Future<Paginated<BorrowOrder>> fetchOrders({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
    String? search,
    DateTime? from,
    DateTime? to,
    int page = 1,
    int perPage = 15,
  }) async {
    final json = await _client.get('/orders', query: {
      'status': status?.apiValue,
      'payment_status': paymentStatus?.name,
      'search': search,
      'from': from == null ? null : OrderDraftItem._formatDateOnly(from),
      'to': to == null ? null : OrderDraftItem._formatDateOnly(to),
      'page': page,
      'per_page': perPage,
    });

    final data = (json['data'] as List?) ?? const [];
    return Paginated<BorrowOrder>(
      items: data.whereType<Map<String, dynamic>>().map(BorrowOrder.fromJson).toList(),
      meta: PageMeta.fromJson(json['meta'] as Map<String, dynamic>?),
    );
  }

  Future<BorrowOrder> fetchOrder(int id) async {
    final json = await _client.get('/orders/$id');
    return BorrowOrder.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<BorrowOrder> createOrder({
    required List<OrderDraftItem> items,
    required String address,
    required String phone,
    required String paymentMethod,
  }) async {
    final json = await _client.post('/orders', body: {
      'items': items.map((item) => item.toJson()).toList(),
      'delivery_address': address,
      'delivery_phone': phone,
      'payment_method': paymentMethod,
    });
    return BorrowOrder.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<BorrowOrder> updateStatus(int orderId, OrderStatus status) async {
    final json = await _client.patch('/orders/$orderId/status', body: {
      'status': status.apiValue,
    });
    return BorrowOrder.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<BorrowOrder> updatePayment(int orderId, PaymentStatus status) async {
    final json = await _client.patch('/orders/$orderId/payment', body: {
      'payment_status': status.name,
    });
    return BorrowOrder.fromJson(json['data'] as Map<String, dynamic>);
  }
}
