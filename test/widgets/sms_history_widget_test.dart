import 'package:cybershield_ai/Screens/user/SmSHistory.dart';
import 'package:cybershield_ai/data/models/detection_settings.dart';
import 'package:cybershield_ai/data/models/report_models.dart';
import 'package:cybershield_ai/data/models/sms_models.dart';
import 'package:cybershield_ai/data/services/health_service.dart';
import 'package:cybershield_ai/data/services/permission_service.dart';
import 'package:cybershield_ai/data/services/report_service.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';
import 'package:cybershield_ai/data/services/settings_service.dart';
import 'package:cybershield_ai/data/services/sms_detection_service.dart';
import 'package:cybershield_ai/data/services/sms_inbox_source_service.dart';
import 'package:cybershield_ai/data/services/sms_log_service.dart';
import 'package:cybershield_ai/features/settings/settings_controller.dart';
import 'package:cybershield_ai/features/sms/sms_detection_controller.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../test_support/asset_mock.dart';

class _FakeSmsDetectionService implements SmsDetectionService {
  @override
  Future<SmsPredictResponse> predictSms(SmsPredictRequest request) async {
    return SmsPredictResponse(
      label: 'spam',
      spamProbability: 0.88,
      threshold: 0.5,
      riskLevel: 'high',
      reasonFlags: const <String>['suspicious link'],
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

class _FakeSettingsService implements SettingsService {
  DetectionSettings _settings = DetectionSettings.defaults();

  @override
  Future<DetectionSettings> loadSettings(String userId) async => _settings;

  @override
  Future<void> saveSettings(String userId, DetectionSettings settings) async {
    _settings = settings;
  }
}

void main() {
  testWidgets('manual SMS check flow renders detection result', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2200));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await mockAssetImages();

    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
    );

    final smsController = SmsDetectionController(
      smsDetectionService: _FakeSmsDetectionService(),
      healthService: _FakeHealthService(),
      historyService: ScanHistoryService(FakeFirebaseFirestore()),
      reportService: _FakeReportService(),
      smsInboxSourceService: DisabledSmsInboxSourceService(),
      permissionService: PermissionService(),
      smsLogService: DisabledSmsLogService(),
      auth: auth,
    );

    final settingsController = SettingsController(
      settingsService: _FakeSettingsService(),
      auth: auth,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SmsDetectionController>.value(
            value: smsController,
          ),
          ChangeNotifierProvider<SettingsController>.value(
            value: settingsController,
          ),
        ],
        child: const MaterialApp(home: SMSHistoryScreen()),
      ),
    );

    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'Urgent! click this link now',
    );
    await tester.tap(find.text('Analyze SMS'));
    await tester.pumpAndSettle();

    expect(find.text('Manual Analysis Result'), findsOneWidget);
    expect(find.text('Label: SPAM'), findsOneWidget);
    expect(find.text('Probability: 88.0%'), findsWidgets);
    expect(find.text('Risk Level: high'), findsWidgets);
    expect(find.text('Flags: suspicious link'), findsWidgets);
  });
}
