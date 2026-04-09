import 'package:cybershield_ai/data/models/dashboard_models.dart';
import 'package:cybershield_ai/data/services/dashboard_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class DashboardController extends ChangeNotifier {
  DashboardController({
    required DashboardService dashboardService,
    required FirebaseAuth auth,
  }) : _dashboardService = dashboardService,
       _auth = auth;

  final DashboardService _dashboardService;
  final FirebaseAuth _auth;

  DashboardMetrics _metrics = DashboardMetrics.empty();
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;

  DashboardMetrics get metrics => _metrics;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _metrics = DashboardMetrics.empty();
      _errorMessage = 'Please sign in to view analytics.';
      _safeNotifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _metrics = await _dashboardService.loadMetrics(uid);
    } on FirebaseException catch (e) {
      _errorMessage =
          e.code == 'permission-denied'
          ? 'Permission denied while loading dashboard analytics.'
          : 'Could not load dashboard analytics.';
    } catch (_) {
      _errorMessage = 'Could not load dashboard analytics.';
    } finally {
      _isLoading = false;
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
