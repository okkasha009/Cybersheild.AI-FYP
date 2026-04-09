import 'package:cybershield_ai/data/models/scan_history_item.dart';

class DashboardStats {
  DashboardStats({
    required this.totalScans,
    required this.totalScamDetections,
    required this.totalSafeDetections,
    required this.totalSuspiciousDetections,
    required this.scamRatePercent,
    required this.smsCount,
    required this.callCount,
    required this.imageCount,
    required this.recentAlerts,
    required this.latestSms,
    required this.latestCall,
    required this.latestImage,
  });

  final int totalScans;
  final int totalScamDetections;
  final int totalSafeDetections;
  final int totalSuspiciousDetections;
  final double scamRatePercent;
  final int smsCount;
  final int callCount;
  final int imageCount;
  final List<ScanHistoryItem> recentAlerts;
  final ScanHistoryItem? latestSms;
  final ScanHistoryItem? latestCall;
  final ScanHistoryItem? latestImage;

  factory DashboardStats.empty() {
    return DashboardStats(
      totalScans: 0,
      totalScamDetections: 0,
      totalSafeDetections: 0,
      totalSuspiciousDetections: 0,
      scamRatePercent: 0,
      smsCount: 0,
      callCount: 0,
      imageCount: 0,
      recentAlerts: const <ScanHistoryItem>[],
      latestSms: null,
      latestCall: null,
      latestImage: null,
    );
  }
}

typedef DashboardMetrics = DashboardStats;
