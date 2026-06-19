import 'dart:async';

import 'package:cybershield_ai/data/models/call_models.dart';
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
import 'package:cybershield_ai/data/services/transcript_source_service.dart';
import 'package:cybershield_ai/features/calls/call_monitoring_controller.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCallDetectionService implements CallDetectionService {
  @override
  Future<CallChunkPredictResponse> predictChunk(
    CallChunkPredictRequest request,
  ) async {
    return CallChunkPredictResponse(
      label: 'scam',
      chunkRisk: 0.9,
      overallRisk: 0.88,
      riskLevel: 'high',
      warning: true,
      signals: const <String>['otp request'],
      recommendedAction: 'warn_user',
      callSessionId: 'session-test-1',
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

class _TestTranscriptSource implements TranscriptSourceService {
  final StreamController<String> _chunks = StreamController<String>.broadcast();
  final StreamController<String> _errors = StreamController<String>.broadcast();

  @override
  bool get isSupported => true;

  @override
  String get sourceLabel => 'test-source';

  @override
  Stream<String> errors() => _errors.stream;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> startListening() async => true;

  @override
  Future<void> stopListening() async {}

  @override
  Stream<String> transcriptChunks() => _chunks.stream;

  void emitChunk(String value) {
    _chunks.add(value);
  }
}

void main() {
  test('processes transcript chunks and triggers warning state', () async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
    );
    final source = _TestTranscriptSource();

    final controller = CallMonitoringController(
      callDetectionService: _FakeCallDetectionService(),
      healthService: _FakeHealthService(),
      historyService: ScanHistoryService(FakeFirebaseFirestore()),
      reportService: _FakeReportService(),
      liveTranscriptSource: source,
      permissionService: PermissionService(),
      callLogService: DisabledCallLogService(),
      callMonitorService: DisabledCallMonitorService(),
      callActionService: _FakeCallActionService(),
      auth: auth,
    );

    await controller.startSession(phoneNumber: '+1555000000');
    await controller.startDemoStream(source);
    source.emitChunk('Please share your OTP now');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(controller.latestChunkResult, isNotNull);
    expect(controller.warningVisible, isTrue);
    expect(controller.history, isNotEmpty);
  });

  test('report submission updates report status', () async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
    );
    final source = _TestTranscriptSource();

    final controller = CallMonitoringController(
      callDetectionService: _FakeCallDetectionService(),
      healthService: _FakeHealthService(),
      historyService: ScanHistoryService(FakeFirebaseFirestore()),
      reportService: _FakeReportService(),
      liveTranscriptSource: source,
      permissionService: PermissionService(),
      callLogService: DisabledCallLogService(),
      callMonitorService: DisabledCallMonitorService(),
      callActionService: _FakeCallActionService(),
      auth: auth,
    );

    await controller.startSession(phoneNumber: '+1555000000');
    await controller.processManualChunk('urgent transfer request');

    final success = await controller.reportCallItem(
      item: controller.history.first,
    );

    expect(success, isTrue);
    expect(controller.history.first.reportStatus, 'reported');
  });
}
