import 'package:cybershield_ai/data/models/call_models.dart';
import 'package:cybershield_ai/data/models/report_models.dart';
import 'package:cybershield_ai/data/models/sms_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SmsPredictResponse', () {
    test('parses stable camelCase payload correctly', () {
      final response = SmsPredictResponse.fromJson(<String, dynamic>{
        'label': 'ham',
        'probability': 0.9908,
        'riskLevel': 'high',
        'flags': <String>['suspicious link'],
        'recommendedAction': 'block',
        'modelVersion': 'sms_v2',
      });

      expect(response.label, 'ham');
      expect(response.spamProbability, closeTo(0.9908, 0.000001));
      expect(response.probabilityPercent, closeTo(99.08, 0.000001));
      expect(response.riskLevel, 'high');
      expect(response.reasonFlags, contains('suspicious link'));
      expect(response.recommendedAction, 'block');
      expect(response.modelVersion, 'sms_v2');
    });

    test('prefers new keys when both new and legacy keys are present', () {
      final response = SmsPredictResponse.fromJson(<String, dynamic>{
        'label': 'spam',
        'probability': 0.81,
        'spam_probability': 0.11,
        'riskLevel': 'high',
        'risk_level': 'low',
        'flags': <String>['new-flag'],
        'reason_flags': <String>['old-flag'],
        'modelVersion': 'new-model',
        'model_version': 'old-model',
      });

      expect(response.spamProbability, closeTo(0.81, 0.000001));
      expect(response.riskLevel, 'high');
      expect(response.reasonFlags, contains('new-flag'));
      expect(response.modelVersion, 'new-model');
    });

    test('parses snake_case payload correctly', () {
      final response = SmsPredictResponse.fromJson(<String, dynamic>{
        'label': 'spam',
        'spam_probability': 0.93,
        'threshold': 0.1,
        'risk_level': 'high',
        'reason_flags': <String>['urgent language', 'suspicious link'],
        'model_version': 'distilbert_sms_spam_v1',
      });

      expect(response.label, 'spam');
      expect(response.spamProbability, 0.93);
      expect(response.threshold, 0.1);
      expect(response.riskLevel, 'high');
      expect(response.reasonFlags, contains('suspicious link'));
      expect(response.modelVersion, 'distilbert_sms_spam_v1');
    });
  });

  group('CallChunkPredictResponse', () {
    test('parses stable camelCase payload correctly', () {
      final response = CallChunkPredictResponse.fromJson(<String, dynamic>{
        'label': 'scam',
        'probability': 0.645,
        'chunkRisk': 0.712,
        'riskLevel': 'medium',
        'flags': <String>['otp request', 'urgency'],
        'recommendedAction': 'warn_user',
        'callSessionId': 'session-123',
      });

      expect(response.label, 'scam');
      expect(response.probability, closeTo(0.645, 0.000001));
      expect(response.probabilityPercent, closeTo(64.5, 0.000001));
      expect(response.chunkRisk, closeTo(0.712, 0.000001));
      expect(response.riskLevel, 'medium');
      expect(response.flags, contains('otp request'));
      expect(response.recommendedAction, 'warn_user');
      expect(response.callSessionId, 'session-123');
    });

    test('prefers new keys when both new and legacy keys are present', () {
      final response = CallChunkPredictResponse.fromJson(<String, dynamic>{
        'label': 'safe',
        'probability': 0.52,
        'overall_risk': 0.11,
        'chunkRisk': 0.44,
        'chunk_risk': 0.99,
        'riskLevel': 'low',
        'risk_level': 'high',
        'flags': <String>['new-flag'],
        'signals': <String>['old-flag'],
        'recommendedAction': 'allow',
        'recommended_action': 'block',
        'callSessionId': 'new-session',
        'call_id': 'legacy-session',
      });

      expect(response.label, 'safe');
      expect(response.probability, closeTo(0.52, 0.000001));
      expect(response.chunkRisk, closeTo(0.44, 0.000001));
      expect(response.riskLevel, 'low');
      expect(response.flags, contains('new-flag'));
      expect(response.recommendedAction, 'allow');
      expect(response.callSessionId, 'new-session');
    });

    test('parses legacy snake_case payload correctly', () {
      final response = CallChunkPredictResponse.fromJson(<String, dynamic>{
        'chunk_risk': 0.89,
        'overall_risk': 0.86,
        'risk_level': 'high',
        'warning': true,
        'signals': <String>['bank impersonation', 'otp request', 'urgency'],
        'recommended_action': 'warn_user',
      });

      expect(response.chunkRisk, 0.89);
      expect(response.overallRisk, 0.86);
      expect(response.warning, isTrue);
      expect(response.signals.length, 3);
      expect(response.recommendedAction, 'warn_user');
    });

    test('parses wrapped payload from data object correctly', () {
      final response = CallChunkPredictResponse.fromJson(<String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'label': 'scam',
          'probability': 0.82,
          'chunkRisk': 0.64,
          'riskLevel': 'high',
          'flags': <String>['otp request'],
          'recommendedAction': 'warn_user',
          'callSessionId': 'session-data-1',
        },
      });

      expect(response.label, 'scam');
      expect(response.probability, closeTo(0.82, 0.000001));
      expect(response.chunkRisk, closeTo(0.64, 0.000001));
      expect(response.probabilityPercent, closeTo(82.0, 0.000001));
      expect(response.chunkRiskPercent, closeTo(64.0, 0.000001));
      expect(response.riskLevel, 'high');
      expect(response.flags, contains('otp request'));
    });

    test('uses probability for chunk risk when chunk risk is absent', () {
      final response = CallChunkPredictResponse.fromJson(<String, dynamic>{
        'label': 'scam',
        'probability': 0.645,
        'riskLevel': 'medium',
        'flags': <String>['urgency'],
      });

      expect(response.probability, closeTo(0.645, 0.000001));
      expect(response.chunkRisk, closeTo(0.645, 0.000001));
      expect(response.probabilityPercent, closeTo(64.5, 0.000001));
      expect(response.chunkRiskPercent, closeTo(64.5, 0.000001));
    });

    test('parses percentage strings safely', () {
      final response = CallChunkPredictResponse.fromJson(<String, dynamic>{
        'label': 'safe',
        'probability': '82%',
        'chunkRisk': '64.5%',
        'riskLevel': 'low',
      });

      expect(response.probability, closeTo(0.82, 0.000001));
      expect(response.chunkRisk, closeTo(0.645, 0.000001));
      expect(response.probabilityPercent, closeTo(82.0, 0.000001));
      expect(response.chunkRiskPercent, closeTo(64.5, 0.000001));
    });
  });

  group('ReportScamResponse', () {
    test('uses fallback values safely', () {
      final response = ReportScamResponse.fromJson(<String, dynamic>{});
      expect(response.success, isFalse);
      expect(response.message, isNotEmpty);
    });
  });
}
