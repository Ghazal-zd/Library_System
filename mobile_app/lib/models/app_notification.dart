class AppNotification {
  const AppNotification({
    required this.id,
    required this.message,
    required this.type,
    this.data = const {},
    this.orderId,
    this.orderItemId,
    this.readAt,
    this.createdAt,
  });

  final int id;
  final String message;
  final String type;
  final Map<String, dynamic> data;
  final int? orderId;
  final int? orderItemId;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool get isUnread => readAt == null;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? 'general',
      data: rawData is Map<String, dynamic> ? rawData : const {},
      orderId: (json['order_id'] as num?)?.toInt(),
      orderItemId: (json['order_item_id'] as num?)?.toInt(),
      readAt: DateTime.tryParse(json['read_at'] as String? ?? ''),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }
}
