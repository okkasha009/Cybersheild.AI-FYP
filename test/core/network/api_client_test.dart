import 'package:cybershield_ai/core/network/api_client.dart';
import 'package:cybershield_ai/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('ApiClient.postJson parses successful object response', () async {
    final mockClient = MockClient((request) async {
      expect(request.method, 'POST');
      return http.Response('{"success": true, "message": "ok"}', 200);
    });

    final apiClient = ApiClient(httpClient: mockClient);
    final result = await apiClient.postJson(
      '/report_scam',
      body: <String, dynamic>{},
    );

    expect(result['success'], true);
  });

  test('ApiClient.postJson maps server status to ApiException', () async {
    final mockClient = MockClient((request) async {
      return http.Response('{"detail": "error"}', 500);
    });

    final apiClient = ApiClient(httpClient: mockClient);

    expect(
      () => apiClient.postJson(
        '/predict_sms',
        body: <String, dynamic>{'text': 'test'},
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiExceptionKind.server,
        ),
      ),
    );
  });
}
