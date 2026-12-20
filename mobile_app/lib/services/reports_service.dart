import '../core/network/api_client.dart';
import '../models/reports.dart';

class ReportsService {
  ReportsService(this._client);

  final ApiClient _client;

  Future<ManagerReport> summary({DateTime? from, DateTime? to}) async {
    final json = await _client.get('/reports/summary', query: _range(from, to));
    return ManagerReport.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<BorrowerReport> me({DateTime? from, DateTime? to}) async {
    final json = await _client.get('/reports/me', query: _range(from, to));
    return BorrowerReport.fromJson(json['data'] as Map<String, dynamic>);
  }

  Map<String, dynamic> _range(DateTime? from, DateTime? to) {
    String? format(DateTime? date) {
      if (date == null) return null;
      final month = date.month.toString().padLeft(2, '0');
      final day = date.day.toString().padLeft(2, '0');
      return '${date.year}-$month-$day';
    }

    return {'from': format(from), 'to': format(to)};
  }
}
