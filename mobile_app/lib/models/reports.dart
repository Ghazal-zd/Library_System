class ReportTotals {
  const ReportTotals({
    this.orders = 0,
    this.borrowedBooks = 0,
    this.activeLoans = 0,
    this.overdueItems = 0,
    this.revenue = 0,
    this.unpaidOrders = 0,
    this.totalSpent = 0,
    this.favorites = 0,
  });

  final int orders;
  final int borrowedBooks;
  final int activeLoans;
  final int overdueItems;
  final double revenue;
  final int unpaidOrders;
  final double totalSpent;
  final int favorites;

  factory ReportTotals.fromJson(Map<String, dynamic> json) {
    return ReportTotals(
      orders: (json['orders'] as num?)?.toInt() ?? 0,
      borrowedBooks: (json['borrowed_books'] as num?)?.toInt() ?? 0,
      activeLoans: (json['active_loans'] as num?)?.toInt() ?? 0,
      overdueItems: (json['overdue_items'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      unpaidOrders: (json['unpaid_orders'] as num?)?.toInt() ?? 0,
      totalSpent: (json['total_spent'] as num?)?.toDouble() ?? 0,
      favorites: (json['favorites'] as num?)?.toInt() ?? 0,
    );
  }
}

class TopBook {
  const TopBook({
    required this.id,
    required this.title,
    required this.author,
    required this.timesBorrowed,
  });

  final int id;
  final String title;
  final String author;
  final int timesBorrowed;

  factory TopBook.fromJson(Map<String, dynamic> json) {
    return TopBook(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      timesBorrowed: json['times_borrowed'] is num
          ? (json['times_borrowed'] as num).toInt()
          : int.tryParse(json['times_borrowed']?.toString() ?? '') ?? 0,
    );
  }
}

class SeriesPoint {
  const SeriesPoint({required this.date, required this.orders, required this.revenue});

  final DateTime date;
  final int orders;
  final double revenue;

  factory SeriesPoint.fromJson(Map<String, dynamic> json) {
    return SeriesPoint(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      orders: (json['orders'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
    );
  }
}

class LowStockBook {
  const LowStockBook({
    required this.id,
    required this.title,
    required this.author,
    required this.quantity,
  });

  final int id;
  final String title;
  final String author;
  final int quantity;

  factory LowStockBook.fromJson(Map<String, dynamic> json) {
    return LowStockBook(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    );
  }
}

class ManagerReport {
  const ManagerReport({
    required this.from,
    required this.to,
    required this.totals,
    required this.ordersByStatus,
    required this.titles,
    required this.copiesAvailable,
    required this.lowStock,
    required this.topBooks,
    required this.series,
  });

  final DateTime from;
  final DateTime to;
  final ReportTotals totals;
  final Map<String, int> ordersByStatus;
  final int titles;
  final int copiesAvailable;
  final List<LowStockBook> lowStock;
  final List<TopBook> topBooks;
  final List<SeriesPoint> series;

  factory ManagerReport.fromJson(Map<String, dynamic> json) {
    final range = json['range'] as Map<String, dynamic>? ?? const {};
    final books = json['books'] as Map<String, dynamic>? ?? const {};
    final rawStatuses = json['orders_by_status'] as Map<String, dynamic>? ?? const {};

    return ManagerReport(
      from: DateTime.tryParse(range['from'] as String? ?? '') ?? DateTime.now(),
      to: DateTime.tryParse(range['to'] as String? ?? '') ?? DateTime.now(),
      totals: ReportTotals.fromJson(json['totals'] as Map<String, dynamic>? ?? const {}),
      ordersByStatus: rawStatuses.map(
        (key, value) => MapEntry(key, (value as num?)?.toInt() ?? 0),
      ),
      titles: (books['titles'] as num?)?.toInt() ?? 0,
      copiesAvailable: (books['copies_available'] as num?)?.toInt() ?? 0,
      lowStock: (books['low_stock'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LowStockBook.fromJson)
          .toList(),
      topBooks: (json['top_books'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TopBook.fromJson)
          .toList(),
      series: (json['series'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SeriesPoint.fromJson)
          .toList(),
    );
  }
}

class BorrowerReport {
  const BorrowerReport({
    required this.from,
    required this.to,
    required this.totals,
    required this.series,
  });

  final DateTime from;
  final DateTime to;
  final ReportTotals totals;
  final List<SeriesPoint> series;

  factory BorrowerReport.fromJson(Map<String, dynamic> json) {
    final range = json['range'] as Map<String, dynamic>? ?? const {};

    return BorrowerReport(
      from: DateTime.tryParse(range['from'] as String? ?? '') ?? DateTime.now(),
      to: DateTime.tryParse(range['to'] as String? ?? '') ?? DateTime.now(),
      totals: ReportTotals.fromJson(json['totals'] as Map<String, dynamic>? ?? const {}),
      series: (json['series'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SeriesPoint.fromJson)
          .toList(),
    );
  }
}
