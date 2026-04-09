import 'package:cybershield_ai/core/constants/endpoints.dart';
import 'package:cybershield_ai/core/network/api_client.dart';
import 'package:cybershield_ai/data/models/report_models.dart';

class ReportService {
  ReportService(this._apiClient);

  final ApiClient _apiClient;

  Future<ReportScamResponse> submitReport(ReportScamRequest request) async {
    final json = await _apiClient.postJson(
      Endpoints.reportScam,
      body: request.toJson(),
    );
    return ReportScamResponse.fromJson(json);
  }
}
