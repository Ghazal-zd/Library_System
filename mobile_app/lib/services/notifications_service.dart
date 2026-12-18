import '../core/network/api_client.dart';
import '../models/app_notification.dart';

class NotificationsResult {
  const NotificationsResult({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;
}

class NotificationsService {
  NotificationsService(this._client);

  final ApiClient _client;

  Future<NotificationsResult> fetchNotifications({bool unreadOnly = false}) async {
    final json = await _client.get('/notifications', query: {'unread': unreadOnly ? 1 : null});
    final data = (json['data'] as List?) ?? const [];
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};

    return NotificationsResult(
      items: data.whereType<Map<String, dynamic>>().map(AppNotification.fromJson).toList(),
      unreadCount: (meta['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> markRead(int id) async {
    await _client.patch('/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _client.patch('/notifications/read-all');
  }
}
