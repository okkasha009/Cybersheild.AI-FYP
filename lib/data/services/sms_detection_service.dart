import 'package:cybershield_ai/core/constants/endpoints.dart';
import 'package:cybershield_ai/core/network/api_client.dart';
import 'package:cybershield_ai/data/models/sms_models.dart';

class SmsDetectionService {
  SmsDetectionService(this._apiClient);

  final ApiClient _apiClient;

  Future<SmsPredictResponse> predictSms(SmsPredictRequest request) async {
    final json = await _apiClient.postJson(
      Endpoints.predictSms,
      body: request.toJson(),
    );
    return SmsPredictResponse.fromJson(json);
  }
}
