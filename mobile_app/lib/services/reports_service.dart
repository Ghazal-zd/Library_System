import '../core/network/api_client.dart';
import '../models/reports.dart';

class ReportsService {
  ReportsService(this._client);

  final ApiClient _client;

  Future<ManagerReport> fetchManagerReport({DateTime? from, DateTime? to}) async {
    final json = await _client.get('/reports/summary', query: _dateRangeQuery(from, to));
    return ManagerReport.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<BorrowerReport> fetchBorrowerReport({DateTime? from, DateTime? to}) async {
    final json = await _client.get('/reports/me', query: _dateRangeQuery(from, to));
    return BorrowerReport.fromJson(json['data'] as Map<String, dynamic>);
  }

  Map<String, dynamic> _dateRangeQuery(DateTime? from, DateTime? to) {
    String? format(DateTime? date) {
      if (date == null) return null;
      final month = date.month.toString().padLeft(2, '0');
      final day = date.day.toString().padLeft(2, '0');
      return '${date.year}-$month-$day';
    }

    return {'from': format(from), 'to': format(to)};
  }
}
