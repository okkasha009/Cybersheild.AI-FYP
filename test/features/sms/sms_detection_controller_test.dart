import 'package:cybershield_ai/core/network/api_exception.dart';
import 'package:cybershield_ai/data/models/report_models.dart';
import 'package:cybershield_ai/data/models/sms_models.dart';
import 'package:cybershield_ai/data/services/health_service.dart';
import 'package:cybershield_ai/data/services/permission_service.dart';
import 'package:cybershield_ai/data/services/report_service.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';
import 'package:cybershield_ai/data/services/sms_detection_service.dart';
import 'package:cybershield_ai/data/services/sms_inbox_source_service.dart';
import 'package:cybershield_ai/data/services/sms_log_service.dart';
import 'package:cybershield_ai/features/sms/sms_detection_controller.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSmsDetectionService implements SmsDetectionService {
  _FakeSmsDetectionService({this.shouldThrow = false});

  final bool shouldThrow;

  @override
  Future<SmsPredictResponse> predictSms(SmsPredictRequest request) async {
    if (shouldThrow) {
      throw ApiException(
        message: 'Backend unavailable',
        kind: ApiExceptionKind.server,
      );
    }

    return SmsPredictResponse(
      label: 'spam',
      spamProbability: 0.92,
      threshold: 0.5,
      riskLevel: 'high',
      reasonFlags: const <String>['urgent language'],
      modelVersion: 'test-model',
    );
  }
}

class _FakeHealthService implements HealthService {
  @override
  Future<bool> checkHealth() async => true;
}

class _FakeReportService implements ReportService {
  @override
  Future<ReportScamResponse> submitReport(ReportScamRequest request) async {
    return ReportScamResponse(success: true, message: 'reported');
  }
}

void main() {
  group('SmsDetectionController', () {
    test('success path stores result and history', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
      );
      final historyService = ScanHistoryService(FakeFirebaseFirestore());

      final controller = SmsDetectionController(
        smsDetectionService: _FakeSmsDetectionService(),
        healthService: _FakeHealthService(),
        historyService: historyService,
        reportService: _FakeReportService(),
        smsInboxSourceService: DisabledSmsInboxSourceService(),
        permissionService: PermissionService(),
        smsLogService: DisabledSmsLogService(),
        auth: auth,
      );

      await controller.checkManualSms('urgent bank request');

      expect(controller.latestResult, isNotNull);
      expect(controller.latestManualResult, isNotNull);
      expect(controller.latestResult!.label, 'spam');
      expect(controller.latestManualResult!.label, 'spam');
      expect(controller.history, isNotEmpty);
      expect(controller.errorMessage, isNull);
    });

    test('error path exposes backend failure', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
      );

      final controller = SmsDetectionController(
        smsDetectionService: _FakeSmsDetectionService(shouldThrow: true),
        healthService: _FakeHealthService(),
        historyService: ScanHistoryService(FakeFirebaseFirestore()),
        reportService: _FakeReportService(),
        smsInboxSourceService: DisabledSmsInboxSourceService(),
        permissionService: PermissionService(),
        smsLogService: DisabledSmsLogService(),
        auth: auth,
      );

      await controller.checkManualSms('test message');

      expect(controller.latestResult, isNull);
      expect(controller.latestManualResult, isNull);
      expect(controller.errorMessage, isNotNull);
      expect(controller.errorMessage, contains('Backend unavailable'));
    });

    test('report flow marks history as reported', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
      );
      final historyService = ScanHistoryService(FakeFirebaseFirestore());

      final controller = SmsDetectionController(
        smsDetectionService: _FakeSmsDetectionService(),
        healthService: _FakeHealthService(),
        historyService: historyService,
        reportService: _FakeReportService(),
        smsInboxSourceService: DisabledSmsInboxSourceService(),
        permissionService: PermissionService(),
        smsLogService: DisabledSmsLogService(),
        auth: auth,
      );

      await controller.checkManualSms('urgent bank request');
      final item = controller.history.first;

      final success = await controller.reportSmsItem(item: item);

      expect(success, isTrue);
      expect(controller.history.first.reportStatus, 'reported');
    });
  });
}
