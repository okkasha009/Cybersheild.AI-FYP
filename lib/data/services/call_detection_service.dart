import 'package:cybershield_ai/core/constants/endpoints.dart';
import 'package:cybershield_ai/core/network/api_client.dart';
import 'package:cybershield_ai/data/models/call_models.dart';

class CallDetectionService {
  CallDetectionService(this._apiClient);

  final ApiClient _apiClient;

  Future<CallChunkPredictResponse> predictChunk(
    CallChunkPredictRequest request,
  ) async {
    final json = await _apiClient.postJson(
      Endpoints.predictCallChunk,
      body: request.toJson(),
    );
    return CallChunkPredictResponse.fromJson(json);
  }
}
