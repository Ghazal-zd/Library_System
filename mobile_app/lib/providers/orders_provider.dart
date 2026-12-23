import 'package:flutter/foundation.dart';

import '../models/borrow_order.dart';
import '../models/page_meta.dart';
import '../services/orders_service.dart';

class OrdersProvider extends ChangeNotifier {
  OrdersProvider(this._service);

  final OrdersService _service;

  List<BorrowOrder> _orders = [];
  PageMeta _meta = const PageMeta();
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;

  OrderStatus? _statusFilter;
  PaymentStatus? _paymentFilter;
  String _query = '';

  List<BorrowOrder> get orders => _orders;
  PageMeta get meta => _meta;
  bool get isLoading => _loading;
  bool get isLoadingMore => _loadingMore;
  String? get error => _error;
  OrderStatus? get statusFilter => _statusFilter;
  PaymentStatus? get paymentFilter => _paymentFilter;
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
      final result = await _service.fetchOrders(
        status: _statusFilter,
        paymentStatus: _paymentFilter,
        search: _query,
        page: page,
      );
      _orders = reset ? result.items : [..._orders, ...result.items];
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

  Future<void> refresh() => load(reset: true); /// Lambda expression that calls load method

  Future<void> setStatusFilter(OrderStatus? status) async {
    if (_statusFilter == status) return;
    _statusFilter = status;
    await load(reset: true);
  }

  Future<void> setPaymentFilter(PaymentStatus? status) async {
    if (_paymentFilter == status) return;
    _paymentFilter = status;
    await load(reset: true);
  }

  Future<void> setQuery(String value) async {
    if (_query == value.trim()) return;
    _query = value.trim();
    await load(reset: true);
  }

  Future<void> clearFilters() async {
    _statusFilter = null;
    _paymentFilter = null;
    _query = '';
    await load(reset: true);
  }

  Future<BorrowOrder> fetchOrder(int id) => _service.fetchOrder(id);

  Future<BorrowOrder> createOrder({
    required List<OrderDraftItem> items,
    required String address,
    required String phone,
    required String paymentMethod,
  }) async {
    final order = await _service.createOrder(
      items: items,
      address: address,
      phone: phone,
      paymentMethod: paymentMethod,
    );
    _orders = [order, ..._orders];
    _meta = PageMeta(
      currentPage: _meta.currentPage,
      lastPage: _meta.lastPage,
      perPage: _meta.perPage,
      total: _meta.total + 1,
    );
    notifyListeners();
    return order;
  }

  Future<BorrowOrder> updateStatus(int orderId, OrderStatus status) async {
    final updated = await _service.updateStatus(orderId, status);
    _replace(updated);
    return updated;
  }

  Future<BorrowOrder> updatePayment(int orderId, PaymentStatus status) async {
    final updated = await _service.updatePayment(orderId, status);
    _replace(updated);
    return updated;
  }

  void _replace(BorrowOrder updated) {
    _orders = _orders.map((order) => order.id == updated.id ? updated : order).toList();
    notifyListeners();
  }

  void reset() {
    _orders = [];
    _meta = const PageMeta();
    _statusFilter = null;
    _paymentFilter = null;
    _query = '';
    _error = null;
    notifyListeners();
  }
}
