import 'package:cybershield_ai/Screens/user/Dashboard.dart';
import 'package:cybershield_ai/data/models/scan_history_item.dart';
import 'package:cybershield_ai/data/services/dashboard_service.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';
import 'package:cybershield_ai/features/dashboard/dashboard_controller.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../test_support/asset_mock.dart';

void main() {
  testWidgets('dashboard renders real Firestore-backed metric values', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2200));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await mockAssetImages();

    final firestore = FakeFirebaseFirestore();
    final historyService = ScanHistoryService(firestore);

    await historyService.saveHistoryItem(
      ScanHistoryItem(
        id: 'sms_1',
        userId: 'u1',
        type: 'sms',
        sourceNumber: '111',
        contentPreview: 'urgent account warning',
        label: 'spam',
        probabilityOrScore: 0.85,
        riskLevel: 'high',
        timestamp: DateTime.now(),
        reportStatus: 'not_reported',
        details: const <String, dynamic>{},
        flags: const <String>['urgent'],
      ),
    );

    final controller = DashboardController(
      dashboardService: DashboardService(historyService),
      auth: MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'u1@example.com'),
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<DashboardController>.value(
        value: controller,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Scam Detection Stats'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.textContaining('Scam Rate'), findsOneWidget);
  });
}
