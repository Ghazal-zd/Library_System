import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../services/notifications_service.dart';

class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider(this._service);

  final NotificationsService _service;

  List<AppNotification> _items = [];
  int _unreadCount = 0;
  bool _loading = false;
  String? _error;

  List<AppNotification> get items => _items;
  int get unreadCount => _unreadCount;
  bool get isLoading => _loading;
  String? get error => _error;

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.fetch();
      _items = result.items;
      _unreadCount = result.unreadCount;
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markRead(AppNotification notification) async {
    if (notification.readAt != null) return;

    final index = _items.indexWhere((item) => item.id == notification.id);
    if (index != -1) {
      final current = _items[index];
      _items[index] = AppNotification(
        id: current.id,
        message: current.message,
        type: current.type,
        data: current.data,
        orderId: current.orderId,
        orderItemId: current.orderItemId,
        readAt: DateTime.now(),
        createdAt: current.createdAt,
      );
      _unreadCount = (_unreadCount - 1).clamp(0, 999);
      notifyListeners();
    }

    try {

      // here calling the service that calls the API to update the notification to read
      await _service.markRead(notification.id);
    } catch (_) {
      // Keep the optimistic update; the next refresh reconciles it.
    }
  }

  Future<void> markAllRead() async {
    _items = _items
        .map((item) => AppNotification(
              id: item.id,
              message: item.message,
              type: item.type,
              data: item.data,
              orderId: item.orderId,
              orderItemId: item.orderItemId,
              readAt: item.readAt ?? DateTime.now(),
              createdAt: item.createdAt,
            ))
        .toList();
    _unreadCount = 0;
    notifyListeners();

    try {
      await _service.markAllRead();
    } catch (_) {
      // Ignore, refresh will restore the real state.
    }
  }

  void reset() {
    _items = [];
    _unreadCount = 0;
    _error = null;
    notifyListeners();
  }
}
