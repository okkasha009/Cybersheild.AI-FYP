import 'package:cybershield_ai/data/models/dashboard_models.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';

class DashboardService {
  DashboardService(this._historyService);

  final ScanHistoryService _historyService;

  Future<DashboardMetrics> loadMetrics(String userId) async {
    return _historyService.fetchDashboardStats(userId);
  }
}
