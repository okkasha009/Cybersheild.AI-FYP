import 'package:cybershield_ai/data/models/detection_settings.dart';
import 'package:cybershield_ai/data/services/settings_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class SettingsController extends ChangeNotifier {
  SettingsController({
    required SettingsService settingsService,
    required FirebaseAuth auth,
  }) : _settingsService = settingsService,
       _auth = auth;

  final SettingsService _settingsService;
  final FirebaseAuth _auth;

  DetectionSettings _settings = DetectionSettings.defaults();
  bool _isLoading = false;
  bool _isDisposed = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  DetectionSettings get settings => _settings;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load({bool force = false}) async {
    if (_isLoading) {
      return;
    }
    if (!force && _hasLoaded) {
      return;
    }

    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _settings = DetectionSettings.defaults();
      _hasLoaded = true;
      _safeNotifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _settings = await _settingsService.loadSettings(uid);
    } catch (e) {
      _errorMessage = 'Could not load settings.';
      if (kDebugMode) {
        debugPrint('Settings load error: $e');
      }
    } finally {
      _isLoading = false;
      _hasLoaded = true;
      _safeNotifyListeners();
    }
  }

  Future<void> setSmsDetection(bool enabled) async {
    await _update(_settings.copyWith(smsDetectionEnabled: enabled));
  }

  Future<void> setCallDetection(bool enabled) async {
    await _update(_settings.copyWith(callDetectionEnabled: enabled));
  }

  Future<void> _update(DetectionSettings next) async {
    final uid = _auth.currentUser?.uid;
    _settings = next;
    _safeNotifyListeners();

    if (uid == null) {
      return;
    }

    try {
      await _settingsService.saveSettings(uid, next);
    } catch (e) {
      _errorMessage = 'Failed to save settings.';
      if (kDebugMode) {
        debugPrint('Settings save error: $e');
      }
      _safeNotifyListeners();
    }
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
