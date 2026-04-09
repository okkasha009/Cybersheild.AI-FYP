import 'package:cybershield_ai/core/constants/endpoints.dart';
import 'package:cybershield_ai/core/network/api_client.dart';

class HealthService {
  HealthService(this._apiClient);

  final ApiClient _apiClient;

  Future<bool> checkHealth() async {
    final response = await _apiClient.getJson(Endpoints.health);
    final status = (response['status'] as String?)?.toLowerCase();
    if (status == null) {
      return true;
    }
    return status == 'ok' || status == 'healthy';
  }
}
