import 'package:cybershield_ai/data/models/scan_history_item.dart';
import 'package:cybershield_ai/data/services/dashboard_service.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';
import 'package:cybershield_ai/features/dashboard/dashboard_controller.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads aggregated dashboard metrics from Firestore history', () async {
    final firestore = FakeFirebaseFirestore();
    final historyService = ScanHistoryService(firestore);
    final dashboardService = DashboardService(historyService);

    await historyService.saveHistoryItem(
      ScanHistoryItem(
        id: '1',
        userId: 'u1',
        type: 'sms',
        sourceNumber: '111',
        contentPreview: 'urgent account alert',
        label: 'spam',
        probabilityOrScore: 0.9,
        riskLevel: 'high',
        timestamp: DateTime.now(),
        reportStatus: 'not_reported',
        details: const <String, dynamic>{},
        flags: const <String>['urgent'],
      ),
    );
    await historyService.saveHistoryItem(
      ScanHistoryItem(
        id: '2',
        userId: 'u1',
        type: 'call',
        sourceNumber: '222',
        contentPreview: 'normal follow up',
        label: 'ham',
        probabilityOrScore: 0.1,
        riskLevel: 'low',
        timestamp: DateTime.now().subtract(const Duration(minutes: 2)),
        reportStatus: 'not_reported',
        details: const <String, dynamic>{},
        flags: const <String>[],
      ),
    );

    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
    );

    final controller = DashboardController(
      dashboardService: dashboardService,
      auth: auth,
    );

    await controller.load();

    expect(controller.errorMessage, isNull);
    expect(controller.metrics.totalScans, 2);
    expect(controller.metrics.totalScamDetections, 1);
    expect(controller.metrics.totalSafeDetections, 1);
    expect(controller.metrics.smsCount, 1);
    expect(controller.metrics.callCount, 1);
    expect(controller.metrics.recentAlerts, isNotEmpty);
  });
}
