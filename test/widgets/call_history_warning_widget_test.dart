import 'dart:async';

import 'package:cybershield_ai/Screens/user/CallHistory.dart';
import 'package:cybershield_ai/data/models/call_models.dart';
import 'package:cybershield_ai/data/models/detection_settings.dart';
import 'package:cybershield_ai/data/models/report_models.dart';
import 'package:cybershield_ai/data/services/call_action_service.dart';
import 'package:cybershield_ai/data/services/call_detection_service.dart';
import 'package:cybershield_ai/data/services/call_log_service.dart';
import 'package:cybershield_ai/data/services/call_monitor_service.dart';
import 'package:cybershield_ai/data/services/file_upload_service.dart';
import 'package:cybershield_ai/data/services/health_service.dart';
import 'package:cybershield_ai/data/services/permission_service.dart';
import 'package:cybershield_ai/data/services/report_service.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';
import 'package:cybershield_ai/data/services/settings_service.dart';
import 'package:cybershield_ai/data/services/transcript_source_service.dart';
import 'package:cybershield_ai/features/calls/call_monitoring_controller.dart';
import 'package:cybershield_ai/features/settings/settings_controller.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../test_support/asset_mock.dart';

class _FakeCallDetectionService implements CallDetectionService {
  @override
  Future<CallChunkPredictResponse> predictChunk(
    CallChunkPredictRequest request,
  ) async {
    return CallChunkPredictResponse(
      label: 'scam',
      chunkRisk: 0.91,
      overallRisk: 0.93,
      riskLevel: 'high',
      warning: true,
      signals: const <String>['bank impersonation'],
      recommendedAction: 'warn_user',
      callSessionId: 'session-test-2',
    );
  }

  @override
  Future<String> transcribeAudio(PickedTranscriptFile audioFile) async {
    return 'fake transcript';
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

class _FakeTranscriptSource implements TranscriptSourceService {
  final StreamController<String> _chunks = StreamController<String>.broadcast();

  @override
  bool get isSupported => true;

  @override
  String get sourceLabel => 'fake';

  @override
  Stream<String> errors() => const Stream<String>.empty();

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> startListening() async => true;

  @override
  Future<void> stopListening() async {}

  @override
  Stream<String> transcriptChunks() => _chunks.stream;
}

class _FakeCallActionService implements CallActionService {
  @override
  bool get canBlockNumber => false;

  @override
  bool get canEndCall => false;

  @override
  Future<CallActionResult> blockNumber(String phoneNumber) async {
    return CallActionResult(
      success: false,
      supported: false,
      message: 'unsupported',
    );
  }

  @override
  Future<CallActionResult> endCall() async {
    return CallActionResult(
      success: false,
      supported: false,
      message: 'unsupported',
    );
  }
}

void main() {
  testWidgets('call warning modal appears for high-risk chunk', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2400));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await mockAssetImages();

    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
    );

    final callController = CallMonitoringController(
      callDetectionService: _FakeCallDetectionService(),
      healthService: _FakeHealthService(),
      historyService: ScanHistoryService(FakeFirebaseFirestore()),
      reportService: _FakeReportService(),
      liveTranscriptSource: _FakeTranscriptSource(),
      permissionService: PermissionService(),
      callLogService: DisabledCallLogService(),
      callMonitorService: DisabledCallMonitorService(),
      callActionService: _FakeCallActionService(),
      auth: auth,
    );

    final settingsController = SettingsController(
      settingsService: _FakeSettingsService(),
      auth: auth,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CallMonitoringController>.value(
            value: callController,
          ),
          ChangeNotifierProvider<SettingsController>.value(
            value: settingsController,
          ),
        ],
        child: const MaterialApp(home: CallHistoryScreen()),
      ),
    );

    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '+1555000');
    await tester.enterText(find.byType(TextField).at(1), 'share your OTP now');
    final analyzeChunkLabel = find.text('Analyze');
    await tester.scrollUntilVisible(
      analyzeChunkLabel,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(analyzeChunkLabel, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Scam Risk Warning'), findsOneWidget);
    expect(
      find.text('Chunk Risk: 91.0% • Overall Risk: 93.0%'),
      findsOneWidget,
    );
    expect(
      find.text('Risk Level: high • SCAM'),
      findsOneWidget,
    );
    expect(
      find.text('Signals: bank impersonation'),
      findsWidgets,
    );
  });
}
