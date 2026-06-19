import 'dart:async';

import 'package:cybershield_ai/core/network/api_exception.dart';
import 'package:cybershield_ai/data/models/call_models.dart';
import 'package:cybershield_ai/data/models/device_logs.dart';
import 'package:cybershield_ai/data/models/report_models.dart';
import 'package:cybershield_ai/data/models/scan_history_item.dart';
import 'package:cybershield_ai/data/models/scan_records.dart';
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
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class CallMonitoringController extends ChangeNotifier {
  CallMonitoringController({
    required CallDetectionService callDetectionService,
    required HealthService healthService,
    required ScanHistoryService historyService,
    required ReportService reportService,
    required TranscriptSourceService liveTranscriptSource,
    required PermissionService permissionService,
    required CallLogService callLogService,
    required CallMonitorService callMonitorService,
    required CallActionService callActionService,
    required FirebaseAuth auth,
  }) : _callDetectionService = callDetectionService,
       _healthService = healthService,
       _historyService = historyService,
       _reportService = reportService,
       _liveTranscriptSource = liveTranscriptSource,
       _permissionService = permissionService,
       _callLogService = callLogService,
       _callMonitorService = callMonitorService,
       _callActionService = callActionService,
       _auth = auth;

  final CallDetectionService _callDetectionService;
  final HealthService _healthService;
  final ScanHistoryService _historyService;
  final ReportService _reportService;
  final TranscriptSourceService _liveTranscriptSource;
  final PermissionService _permissionService;
  final CallLogService _callLogService;
  final CallMonitorService _callMonitorService;
  final CallActionService _callActionService;
  final FirebaseAuth _auth;

  bool _isMonitoring = false;
  bool _isLoadingHistory = false;
  bool _isLoadingDeviceCallLogs = false;
  bool _hasCallLogPermission = false;
  bool _phonePermissionDeniedForever = false;
  bool _hasPhoneStatePermission = false;
  bool _hasMicrophonePermission = false;
  bool _isCallStateMonitoring = false;
  bool _hasRequestedCallPermission = false;
  bool _isBackendHealthy = true;
  bool _isCheckingBackendHealth = false;
  bool _isEnsuringCallPermission = false;
  bool _isDisposed = false;
  String? _errorMessage;

  String _callId = '';
  String _phoneNumber = 'unknown_number';
  String _liveCallStateLabel = 'idle';
  String? _activeCallNumber;
  CallChunkPredictResponse? _latestChunkResult;
  List<ScanHistoryItem> _history = <ScanHistoryItem>[];
  List<DeviceCallLogEntry> _deviceCallLogs = <DeviceCallLogEntry>[];
  final Set<String> _analyzingDeviceCallIds = <String>{};
  final Map<String, CallChunkPredictResponse> _deviceCallResults =
      <String, CallChunkPredictResponse>{};
  bool _warningVisible = false;
  String _activeTranscriptMode = 'none';

  StreamSubscription<String>? _chunkSubscription;
  StreamSubscription<String>? _errorSubscription;
  StreamSubscription<CallMonitorEvent>? _callStateSubscription;

  bool get isMonitoring => _isMonitoring;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isLoadingDeviceCallLogs => _isLoadingDeviceCallLogs;
  bool get isBackendHealthy => _isBackendHealthy;
  bool get hasCallLogPermission => _hasCallLogPermission;
  bool get phonePermissionDeniedForever => _phonePermissionDeniedForever;
  bool get hasPhoneStatePermission => _hasPhoneStatePermission;
  bool get hasMicrophonePermission => _hasMicrophonePermission;
  bool get isCallStateMonitoring => _isCallStateMonitoring;
  String? get errorMessage => _errorMessage;
  String get callId => _callId;
  String get phoneNumber => _phoneNumber;
  String get liveCallStateLabel => _liveCallStateLabel;
  String? get activeCallNumber => _activeCallNumber;
  CallChunkPredictResponse? get latestChunkResult => _latestChunkResult;
  List<ScanHistoryItem> get history => _history;
  List<DeviceCallLogEntry> get deviceCallLogs => _deviceCallLogs;
  bool get warningVisible => _warningVisible;
  String get activeTranscriptMode => _activeTranscriptMode;
  bool get deviceCallLogsSupported => _callLogService.isSupported;
  bool get callStateMonitoringSupported => _callMonitorService.isSupported;
  bool get canEndCall => _callActionService.canEndCall;
  bool get canBlockNumber => _callActionService.canBlockNumber;

  bool isAnalyzingDeviceCall(String callId) {
    return _analyzingDeviceCallIds.contains(callId);
  }

  CallChunkPredictResponse? resultForDeviceCall(String callId) {
    return _deviceCallResults[callId];
  }

  Future<void> loadHistory() async {
    if (_isLoadingHistory) {
      return;
    }

    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _history = <ScanHistoryItem>[];
      _safeNotifyListeners();
      return;
    }

    _isLoadingHistory = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final records = await _historyService.fetchCallScans(uid, limit: 200);
      _history = records
          .map((record) => record.toHistoryItem())
          .toList(growable: false);
    } on FirebaseException catch (e) {
      _errorMessage = e.code == 'permission-denied'
          ? 'Permission denied while loading call history.'
          : 'Failed to load call history.';
    } catch (_) {
      _errorMessage = 'Failed to load call history.';
    } finally {
      _isLoadingHistory = false;
      _safeNotifyListeners();
    }
  }

  Future<void> checkBackendHealth() async {
    if (_isCheckingBackendHealth) {
      return;
    }

    _isCheckingBackendHealth = true;
    try {
      _isBackendHealthy = await _healthService.checkHealth();
    } catch (_) {
      _isBackendHealthy = false;
    } finally {
      _isCheckingBackendHealth = false;
      _safeNotifyListeners();
    }
  }

  Future<void> ensureCallPermissionsAndLoad({bool forceRequest = false}) async {
    if (_isEnsuringCallPermission) {
      return;
    }

    _isEnsuringCallPermission = true;
    try {
      if (!_permissionService.isAndroid || !_callLogService.isSupported) {
        _hasCallLogPermission = false;
        _phonePermissionDeniedForever = false;
        _deviceCallLogs = <DeviceCallLogEntry>[];
        _safeNotifyListeners();
        return;
      }

      final status = await _permissionService.getCallLogPermissionStatus();
      if (status == AppPermissionStatus.granted) {
        _hasCallLogPermission = true;
        _phonePermissionDeniedForever = false;
        await _syncPhoneAndMicPermissions();
        if (_deviceCallLogs.isEmpty) {
          await loadDeviceCallLogs();
        }
        await _startCallStateMonitoring();
        _safeNotifyListeners();
        return;
      }

      if (!forceRequest && _hasRequestedCallPermission) {
        _hasCallLogPermission = false;
        _phonePermissionDeniedForever =
            status == AppPermissionStatus.permanentlyDenied;
        _safeNotifyListeners();
        return;
      }

      _hasRequestedCallPermission = true;
      final requested = await _permissionService.requestCallLogPermission();
      _hasCallLogPermission = requested == AppPermissionStatus.granted;
      _phonePermissionDeniedForever =
          requested == AppPermissionStatus.permanentlyDenied;

      await _syncPhoneAndMicPermissions();

      if (_hasCallLogPermission) {
        await loadDeviceCallLogs();
        await _startCallStateMonitoring();
        return;
      }

      _errorMessage = _phonePermissionDeniedForever
          ? 'Phone permission is permanently denied. Enable it from app settings.'
          : 'Phone permission denied. Allow call access to load real call logs.';
      _safeNotifyListeners();
    } finally {
      _isEnsuringCallPermission = false;
    }
  }

  Future<void> requestCallPermissions() async {
    await ensureCallPermissionsAndLoad(forceRequest: true);
  }

  Future<void> openPermissionSettings() async {
    await _permissionService.openSettings();
  }

  Future<void> loadDeviceCallLogs({int limit = 200}) async {
    if (!_hasCallLogPermission) {
      return;
    }

    if (_isLoadingDeviceCallLogs) {
      return;
    }

    _isLoadingDeviceCallLogs = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _deviceCallLogs = await _callLogService.fetchRecentCalls(limit: limit);
    } catch (_) {
      _errorMessage = 'Failed to load device call logs.';
    } finally {
      _isLoadingDeviceCallLogs = false;
      _safeNotifyListeners();
    }
  }

  Future<void> _syncPhoneAndMicPermissions() async {
    final phoneStatus = await _permissionService
        .getPhoneStatePermissionStatus();
    _hasPhoneStatePermission = phoneStatus == AppPermissionStatus.granted;

    final micStatus = await _permissionService.getMicrophonePermissionStatus();
    _hasMicrophonePermission = micStatus == AppPermissionStatus.granted;
  }

  Future<void> _startCallStateMonitoring() async {
    if (!_callMonitorService.isSupported || !_hasPhoneStatePermission) {
      _isCallStateMonitoring = false;
      _safeNotifyListeners();
      return;
    }

    await _callStateSubscription?.cancel();
    _callStateSubscription = _callMonitorService.callStateStream().listen(
      (event) async {
        _activeCallNumber = event.phoneNumber;
        _liveCallStateLabel = _labelForCallState(event.state);

        if (event.state == LiveCallState.active) {
          final detectedNumber = (event.phoneNumber ?? '').trim();
          if (!_isMonitoring) {
            await startSession(
              phoneNumber: detectedNumber.isEmpty
                  ? _phoneNumber
                  : detectedNumber,
            );
          }

          if (_activeTranscriptMode == 'none') {
            await startLiveSpeechStream();
          }
        }

        if (event.state == LiveCallState.ended && _isMonitoring) {
          await stopSession();
        }

        _safeNotifyListeners();
      },
      onError: (_) {
        _isCallStateMonitoring = false;
        _errorMessage = 'Could not monitor live call state on this device.';
        _safeNotifyListeners();
      },
      cancelOnError: false,
    );

    _isCallStateMonitoring = true;
    _safeNotifyListeners();
  }

  String _labelForCallState(LiveCallState state) {
    switch (state) {
      case LiveCallState.idle:
        return 'idle';
      case LiveCallState.incoming:
        return 'incoming';
      case LiveCallState.outgoing:
        return 'outgoing';
      case LiveCallState.active:
        return 'active';
      case LiveCallState.ended:
        return 'ended';
    }
  }

  Future<void> startSession({required String phoneNumber}) async {
    _callId = 'call_${DateTime.now().microsecondsSinceEpoch}';
    _phoneNumber = phoneNumber.trim().isEmpty ? 'unknown_number' : phoneNumber;
    _latestChunkResult = null;
    _warningVisible = false;
    _isMonitoring = true;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  Future<void> stopSession() async {
    await _errorSubscription?.cancel();
    await _chunkSubscription?.cancel();
    await _liveTranscriptSource.stopListening();
    _errorSubscription = null;
    _chunkSubscription = null;
    _isMonitoring = false;
    _activeTranscriptMode = 'none';
    _safeNotifyListeners();
  }

  Future<void> processManualChunk(String textChunk) async {
    final chunk = textChunk.trim();
    if (chunk.isEmpty) {
      _errorMessage = 'Please enter transcript text.';
      _safeNotifyListeners();
      return;
    }
    if (!_isMonitoring) {
      await startSession(phoneNumber: _phoneNumber);
    }
    await _predictAndPersist(chunk);
  }

  Future<String> transcribeAudio(PickedTranscriptFile audioFile) {
    return _callDetectionService.transcribeAudio(audioFile);
  }

  Future<void> startDemoStream(TranscriptSourceService source) async {
    await _startTranscriptSource(source);
  }

  Future<void> startLiveSpeechStream() async {
    final current = await _permissionService.getMicrophonePermissionStatus();
    if (current != AppPermissionStatus.granted) {
      final requested = await _permissionService.requestMicrophonePermission();
      _hasMicrophonePermission = requested == AppPermissionStatus.granted;
      if (!_hasMicrophonePermission) {
        _errorMessage =
            'Microphone permission denied. Live transcript mode cannot start.';
        _safeNotifyListeners();
        return;
      }
    } else {
      _hasMicrophonePermission = true;
    }

    await _startTranscriptSource(_liveTranscriptSource);
  }

  Future<void> _startTranscriptSource(TranscriptSourceService source) async {
    if (!_isMonitoring) {
      await startSession(phoneNumber: _phoneNumber);
    }

    final ready = await source.initialize();
    if (!ready || !source.isSupported) {
      _errorMessage =
          'Speech recognition is unavailable or permission was denied on this device.';
      _isMonitoring = false;
      _safeNotifyListeners();
      return;
    }

    final started = await source.startListening();
    if (!started) {
      _errorMessage = 'Could not start transcript stream.';
      _isMonitoring = false;
      _safeNotifyListeners();
      return;
    }

    _activeTranscriptMode = source.sourceLabel;

    await _errorSubscription?.cancel();
    await _chunkSubscription?.cancel();
    _errorSubscription = source.errors().listen((error) {
      _errorMessage = error;
      _safeNotifyListeners();
    });

    _chunkSubscription = source.transcriptChunks().listen(
      (chunk) async {
        await _predictAndPersist(chunk);
      },
      onError: (_) {
        _errorMessage = 'Transcript source failed.';
        _isMonitoring = false;
        _safeNotifyListeners();
      },
      onDone: () {
        _isMonitoring = false;
        _safeNotifyListeners();
      },
      cancelOnError: true,
    );
  }

  Future<CallActionResult> endCallAction() async {
    final result = await _callActionService.endCall();
    if (result.success) {
      await stopSession();
    }
    return result;
  }

  Future<CallActionResult> blockNumberAction() {
    return _callActionService.blockNumber(_phoneNumber);
  }

  Future<void> analyzeDeviceCallEntry(
    DeviceCallLogEntry entry, {
    String? transcriptText,
  }) async {
    final chunk = (transcriptText ?? entry.transcriptText ?? '').trim();
    if (chunk.isEmpty) {
      _errorMessage =
          'No transcript text is available for this call. Add transcript text to analyze.';
      _safeNotifyListeners();
      return;
    }

    if (_analyzingDeviceCallIds.contains(entry.id)) {
      return;
    }

    _analyzingDeviceCallIds.add(entry.id);
    _errorMessage = null;
    _safeNotifyListeners();

    _callId = 'call_${DateTime.now().microsecondsSinceEpoch}';
    _phoneNumber = entry.phoneNumber;

    final result = await _predictAndPersist(chunk, sourceCall: entry);
    if (result != null) {
      _deviceCallResults[entry.id] = result;
    }

    _analyzingDeviceCallIds.remove(entry.id);
    _safeNotifyListeners();
  }

  Future<bool> reportCallItem({
    required ScanHistoryItem item,
    String extraNotes = 'manual user report',
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _errorMessage = 'Please sign in first.';
      _safeNotifyListeners();
      return false;
    }

    try {
      final request = ReportScamRequest(
        itemId: item.id,
        type: 'call',
        phoneNumber: item.sourceNumber,
        content: item.contentPreview,
        predictionLabel: item.label,
        probability: item.probabilityOrScore,
        extraNotes: extraNotes,
      );
      final response = await _reportService.submitReport(request);
      if (!response.success) {
        _errorMessage = response.message;
        _safeNotifyListeners();
        return false;
      }

      await _historyService.markReported(
        uid,
        item.id,
        reportMetadata: <String, dynamic>{
          'type': 'call',
          'message': response.message,
          'probability': item.probabilityOrScore,
        },
      );

      _history = _history
          .map(
            (e) => e.id == item.id ? e.copyWith(reportStatus: 'reported') : e,
          )
          .toList(growable: false);
      _safeNotifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _safeNotifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Failed to submit report.';
      _safeNotifyListeners();
      return false;
    }
  }

  Future<CallChunkPredictResponse?> _predictAndPersist(
    String chunk, {
    DeviceCallLogEntry? sourceCall,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _errorMessage = 'Please sign in first.';
      _safeNotifyListeners();
      return null;
    }

    try {
      final request = CallChunkPredictRequest(
        callId: _callId,
        phoneNumber: _phoneNumber,
        textChunk: chunk,
      );
      final result = await _callDetectionService.predictChunk(request);
      _latestChunkResult = result;
      _warningVisible = result.warning;

      final now = DateTime.now();
      final sourcePhone = (sourceCall?.phoneNumber ?? _phoneNumber).trim();
      final sourceName = sourceCall?.callerName?.trim();
      final sourceType = sourceCall?.callType ?? 'unknown';
      final sourceDuration = sourceCall?.durationSeconds ?? 0;
      final resolvedLabel = _resolveResultLabel(result);
      final historyItem = ScanHistoryItem(
        id: 'call_${now.microsecondsSinceEpoch}',
        userId: uid,
        type: 'call',
        sourceNumber: sourcePhone.isEmpty ? 'unknown_number' : sourcePhone,
        contentPreview: _preview(chunk),
        label: resolvedLabel,
        probabilityOrScore: result.probability,
        riskLevel: result.riskLevel,
        timestamp: now,
        reportStatus: 'not_reported',
        details: <String, dynamic>{
          'callSessionId': result.callSessionId,
          'probability': result.probability,
          'chunkRisk': result.chunkRisk,
          'riskLevel': result.riskLevel,
          'recommendedAction': result.recommendedAction,
          'call_id': _callId,
          'chunk_risk': result.chunkRisk,
          'recommended_action': result.recommendedAction,
          'callType': sourceType,
          'durationSeconds': sourceDuration,
          if (sourceName != null && sourceName.isNotEmpty)
            'callerName': sourceName,
          if (sourceCall != null)
            'source_call_timestamp': sourceCall.timestamp.toIso8601String(),
        },
        flags: result.flags,
      );

      await _historyService.saveCallScan(
        CallScanRecord(
          id: historyItem.id,
          userId: uid,
          transcriptText: chunk,
          label: resolvedLabel,
          probability: result.probability,
          timestamp: now,
          phoneNumber: sourcePhone.isEmpty ? 'unknown_number' : sourcePhone,
          callerName: sourceName,
          callType: sourceType,
          durationSeconds: sourceDuration,
          riskLevel: result.riskLevel,
          flags: result.flags,
          extra: <String, dynamic>{
            'callSessionId': result.callSessionId,
            'probability': result.probability,
            'chunkRisk': result.chunkRisk,
            'riskLevel': result.riskLevel,
            'recommendedAction': result.recommendedAction,
            'call_id': _callId,
            'chunk_risk': result.chunkRisk,
            'recommended_action': result.recommendedAction,
            'callType': sourceType,
            'durationSeconds': sourceDuration,
            if (sourceCall != null)
              'source_call_timestamp': sourceCall.timestamp.toIso8601String(),
          },
        ),
      );
      _history = <ScanHistoryItem>[historyItem, ..._history];
      _safeNotifyListeners();
      return result;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _safeNotifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Could not analyze call chunk.';
      _safeNotifyListeners();
      return null;
    }
  }

  String _resolveResultLabel(CallChunkPredictResponse result) {
    final label = result.label.trim();
    if (label.isNotEmpty) {
      return label;
    }
    return result.warning ? 'scam' : 'safe';
  }

  void dismissWarning() {
    _warningVisible = false;
    _safeNotifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    _safeNotifyListeners();
  }

  String _preview(String text) {
    const maxLen = 160;
    if (text.length <= maxLen) {
      return text;
    }
    return '${text.substring(0, maxLen)}...';
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _errorSubscription?.cancel();
    _chunkSubscription?.cancel();
    _callStateSubscription?.cancel();
    super.dispose();
  }
}
