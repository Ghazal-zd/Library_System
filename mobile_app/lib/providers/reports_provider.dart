import 'package:flutter/foundation.dart';

import '../models/reports.dart';
import '../services/reports_service.dart';

class ReportsProvider extends ChangeNotifier {
  ReportsProvider(this._service);

  final ReportsService _service;

  ManagerReport? _managerReport;
  BorrowerReport? _borrowerReport;
  bool _loading = false;
  String? _error;
  DateTime? _from;
  DateTime? _to;

  ManagerReport? get managerReport => _managerReport;
  BorrowerReport? get borrowerReport => _borrowerReport;
  bool get isLoading => _loading;
  String? get error => _error;
  DateTime? get from => _from;
  DateTime? get to => _to;

  Future<void> loadManagerReport({DateTime? from, DateTime? to}) async {
    _from = from;
    _to = to;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _managerReport = await _service.fetchManagerReport(from: from, to: to);
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadBorrowerReport({DateTime? from, DateTime? to}) async {
    _from = from;
    _to = to;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _borrowerReport = await _service.fetchBorrowerReport(from: from, to: to);
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
