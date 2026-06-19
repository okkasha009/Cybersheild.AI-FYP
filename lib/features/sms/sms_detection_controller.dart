import 'package:cybershield_ai/core/network/api_exception.dart';
import 'package:cybershield_ai/data/models/device_logs.dart';
import 'package:cybershield_ai/data/models/report_models.dart';
import 'package:cybershield_ai/data/models/scan_history_item.dart';
import 'package:cybershield_ai/data/models/scan_records.dart';
import 'package:cybershield_ai/data/models/sms_models.dart';
import 'package:cybershield_ai/data/services/health_service.dart';
import 'package:cybershield_ai/data/services/permission_service.dart';
import 'package:cybershield_ai/data/services/report_service.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';
import 'package:cybershield_ai/data/services/sms_inbox_source_service.dart';
import 'package:cybershield_ai/data/services/sms_detection_service.dart';
import 'package:cybershield_ai/data/services/sms_log_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class SmsDetectionController extends ChangeNotifier {
  SmsDetectionController({
    required SmsDetectionService smsDetectionService,
    required HealthService healthService,
    required ScanHistoryService historyService,
    required ReportService reportService,
    required SmsInboxSourceService smsInboxSourceService,
    required PermissionService permissionService,
    required SmsLogService smsLogService,
    required FirebaseAuth auth,
  }) : _smsDetectionService = smsDetectionService,
       _healthService = healthService,
       _historyService = historyService,
       _reportService = reportService,
       _smsInboxSourceService = smsInboxSourceService,
       _permissionService = permissionService,
       _smsLogService = smsLogService,
       _auth = auth;

  final SmsDetectionService _smsDetectionService;
  final HealthService _healthService;
  final ScanHistoryService _historyService;
  final ReportService _reportService;
  final SmsInboxSourceService _smsInboxSourceService;
  final PermissionService _permissionService;
  final SmsLogService _smsLogService;
  final FirebaseAuth _auth;

  bool _isChecking = false;
  bool _isLoadingHistory = false;
  bool _isLoadingDeviceSms = false;
  bool _isBackendHealthy = true;
  bool _isCheckingBackendHealth = false;
  bool _isEnsuringSmsPermission = false;
  bool _isDisposed = false;
  bool _hasSmsPermission = false;
  bool _smsPermissionDeniedForever = false;
  bool _hasRequestedSmsPermission = false;
  String? _errorMessage;
  SmsPredictResponse? _latestResult;
  SmsPredictResponse? _latestManualResult;
  List<ScanHistoryItem> _history = <ScanHistoryItem>[];
  List<DeviceSmsLog> _deviceSmsLogs = <DeviceSmsLog>[];
  final Set<String> _analyzingDeviceSmsIds = <String>{};
  final Map<String, SmsPredictResponse> _deviceSmsResults =
      <String, SmsPredictResponse>{};
  bool _automaticScanEnabled = false;

  bool get isChecking => _isChecking;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isLoadingDeviceSms => _isLoadingDeviceSms;
  bool get isBackendHealthy => _isBackendHealthy;
  bool get hasSmsPermission => _hasSmsPermission;
  bool get smsPermissionDeniedForever => _smsPermissionDeniedForever;
  String? get errorMessage => _errorMessage;
  SmsPredictResponse? get latestResult => _latestResult;
  SmsPredictResponse? get latestManualResult => _latestManualResult;
  List<ScanHistoryItem> get history => _history;
  List<DeviceSmsLog> get deviceSmsLogs => _deviceSmsLogs;
  bool get automaticScanEnabled => _automaticScanEnabled;
  bool get automaticScanSupported =>
      _smsLogService.isSupported || _smsInboxSourceService.isSupported;
  bool get deviceSmsSupported => _smsLogService.isSupported;

  bool get hasSignedInUser => _auth.currentUser != null;

  bool isAnalyzingDeviceSms(String messageId) {
    return _analyzingDeviceSmsIds.contains(messageId);
  }

  SmsPredictResponse? resultForDeviceSms(String messageId) {
    return _deviceSmsResults[messageId];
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
      final records = await _historyService.fetchSmsScans(uid, limit: 200);
      _history = records
          .map((record) => record.toHistoryItem())
          .toList(growable: false);
    } on FirebaseException catch (e) {
      _errorMessage = e.code == 'permission-denied'
          ? 'Permission denied while loading SMS history.'
          : 'Failed to load SMS history.';
    } catch (_) {
      _errorMessage = 'Failed to load SMS history.';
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

  Future<void> ensureSmsPermissionAndLoad({bool forceRequest = false}) async {
    if (_isEnsuringSmsPermission) {
      return;
    }

    _isEnsuringSmsPermission = true;
    try {
      if (!_permissionService.isAndroid || !_smsLogService.isSupported) {
        _hasSmsPermission = false;
        _smsPermissionDeniedForever = false;
        _deviceSmsLogs = <DeviceSmsLog>[];
        _safeNotifyListeners();
        return;
      }

      final current = await _permissionService.getSmsPermissionStatus();
      if (current == AppPermissionStatus.granted) {
        _hasSmsPermission = true;
        _smsPermissionDeniedForever = false;
        if (_deviceSmsLogs.isEmpty) {
          await loadDeviceSmsLogs();
        } else {
          _safeNotifyListeners();
        }
        return;
      }

      if (!forceRequest && _hasRequestedSmsPermission) {
        _hasSmsPermission = false;
        _smsPermissionDeniedForever =
            current == AppPermissionStatus.permanentlyDenied;
        _safeNotifyListeners();
        return;
      }

      _hasRequestedSmsPermission = true;
      final requested = await _permissionService.requestSmsPermission();
      _hasSmsPermission = requested == AppPermissionStatus.granted;
      _smsPermissionDeniedForever =
          requested == AppPermissionStatus.permanentlyDenied;

      if (_hasSmsPermission) {
        await loadDeviceSmsLogs();
        return;
      }

      _errorMessage = _smsPermissionDeniedForever
          ? 'SMS permission is permanently denied. Enable it from app settings.'
          : 'SMS permission denied. Allow SMS access to load real device messages.';
      _safeNotifyListeners();
    } finally {
      _isEnsuringSmsPermission = false;
    }
  }

  Future<void> requestSmsPermission() async {
    await ensureSmsPermissionAndLoad(forceRequest: true);
  }

  Future<void> openPermissionSettings() async {
    await _permissionService.openSettings();
  }

  Future<void> loadDeviceSmsLogs({int limit = 200}) async {
    if (!_hasSmsPermission) {
      return;
    }

    if (_isLoadingDeviceSms) {
      return;
    }

    _isLoadingDeviceSms = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _deviceSmsLogs = await _smsLogService.fetchInboxMessages(limit: limit);
    } catch (_) {
      _errorMessage = 'Failed to load SMS inbox messages.';
    } finally {
      _isLoadingDeviceSms = false;
      _safeNotifyListeners();
    }
  }

  Future<void> analyzeDeviceSms(DeviceSmsLog sms) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _errorMessage = 'Please sign in first.';
      _safeNotifyListeners();
      return;
    }

    final text = sms.messageText.trim();
    if (text.isEmpty) {
      _errorMessage = 'Selected SMS has no text to analyze.';
      _safeNotifyListeners();
      return;
    }

    if (_analyzingDeviceSmsIds.contains(sms.id)) {
      return;
    }

    _analyzingDeviceSmsIds.add(sms.id);
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final request = SmsPredictRequest(text: text);
      final response = await _smsDetectionService.predictSms(request);
      _latestResult = response;
      _deviceSmsResults[sms.id] = response;

      final now = DateTime.now();
      final historyItem = ScanHistoryItem(
        id: 'sms_${now.microsecondsSinceEpoch}',
        userId: uid,
        type: 'sms',
        sourceNumber: sms.sender,
        contentPreview: _preview(text),
        label: response.label,
        probabilityOrScore: response.spamProbability,
        riskLevel: response.riskLevel,
        timestamp: now,
        reportStatus: 'not_reported',
        details: <String, dynamic>{
          'threshold': response.threshold,
          'model_version': response.modelVersion,
          'raw_text': text,
          'source_sms_id': sms.id,
          'source_message_timestamp': sms.timestamp.toIso8601String(),
          'source': 'device_inbox',
        },
        flags: response.reasonFlags,
      );

      await _historyService.saveSmsScan(
        SmsScanRecord(
          id: historyItem.id,
          userId: uid,
          messageText: text,
          label: response.label,
          probability: response.spamProbability,
          timestamp: now,
          sender: sms.displaySender,
          phoneNumber: sms.sender,
          riskLevel: response.riskLevel,
          flags: response.reasonFlags,
          extra: <String, dynamic>{
            'threshold': response.threshold,
            'model_version': response.modelVersion,
            'raw_text': text,
            'source_sms_id': sms.id,
            'source_message_timestamp': sms.timestamp.toIso8601String(),
            'source': 'device_inbox',
          },
        ),
      );

      _history = <ScanHistoryItem>[historyItem, ..._history];
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not analyze selected SMS.';
    } finally {
      _analyzingDeviceSmsIds.remove(sms.id);
      _safeNotifyListeners();
    }
  }

  Future<void> checkManualSms(String text) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _errorMessage = 'Please sign in first.';
      _safeNotifyListeners();
      return;
    }

    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Please enter SMS text to check.';
      _safeNotifyListeners();
      return;
    }

    _isChecking = true;
    _errorMessage = null;
    _latestManualResult = null;
    _safeNotifyListeners();

    try {
      final request = SmsPredictRequest(text: trimmed);
      final response = await _smsDetectionService.predictSms(request);
      _latestResult = response;
      _latestManualResult = response;

      final now = DateTime.now();
      final item = ScanHistoryItem(
        id: 'sms_${now.microsecondsSinceEpoch}',
        userId: uid,
        type: 'sms',
        sourceNumber: 'manual_input',
        contentPreview: _preview(trimmed),
        label: response.label,
        probabilityOrScore: response.spamProbability,
        riskLevel: response.riskLevel,
        timestamp: now,
        reportStatus: 'not_reported',
        details: <String, dynamic>{
          'threshold': response.threshold,
          'model_version': response.modelVersion,
          'raw_text': trimmed,
        },
        flags: response.reasonFlags,
      );

      await _historyService.saveSmsScan(
        SmsScanRecord(
          id: item.id,
          userId: uid,
          messageText: trimmed,
          label: response.label,
          probability: response.spamProbability,
          timestamp: now,
          sender: null,
          phoneNumber: null,
          riskLevel: response.riskLevel,
          flags: response.reasonFlags,
          extra: <String, dynamic>{
            'threshold': response.threshold,
            'model_version': response.modelVersion,
            'raw_text': trimmed,
          },
        ),
      );
      _history = <ScanHistoryItem>[item, ..._history];
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not process SMS right now.';
    } finally {
      _isChecking = false;
      _safeNotifyListeners();
    }
  }

  Future<bool> reportSmsItem({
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
        type: 'sms',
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
          'type': 'sms',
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

  void clearError() {
    _errorMessage = null;
    _safeNotifyListeners();
  }

  Future<bool> enableAutomaticInboxScanning() async {
    if (!automaticScanSupported) {
      _errorMessage =
          'Automatic inbox scanning is currently unavailable on this platform.';
      _automaticScanEnabled = false;
      _safeNotifyListeners();
      return false;
    }

    await ensureSmsPermissionAndLoad(forceRequest: true);
    _automaticScanEnabled = _hasSmsPermission;
    _safeNotifyListeners();
    return _automaticScanEnabled;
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
    super.dispose();
  }
}
