import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cybershield_ai/data/models/dashboard_models.dart';
import 'package:cybershield_ai/data/models/scan_history_item.dart';
import 'package:cybershield_ai/data/models/scan_records.dart';

class ScanHistoryService {
  ScanHistoryService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _smsCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('sms_scans');
  }

  CollectionReference<Map<String, dynamic>> _callCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('call_scans');
  }

  CollectionReference<Map<String, dynamic>> _imageCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('image_scans');
  }

  CollectionReference<Map<String, dynamic>> _reportsCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('reports');
  }

  Future<void> saveSmsScan(SmsScanRecord record) async {
    await _smsCollection(
      record.userId,
    ).doc(record.id).set(record.toFirestore());
  }

  Future<void> saveCallScan(CallScanRecord record) async {
    await _callCollection(
      record.userId,
    ).doc(record.id).set(record.toFirestore());
  }

  Future<void> saveImageScan(ImageScanRecord record) async {
    await _imageCollection(
      record.userId,
    ).doc(record.id).set(record.toFirestore());
  }

  Future<List<SmsScanRecord>> fetchSmsScans(
    String userId, {
    int limit = 100,
  }) async {
    final snap = await _smsCollection(
      userId,
    ).orderBy('timestamp', descending: true).limit(limit).get();

    return snap.docs
        .map((d) => SmsScanRecord.fromFirestore(d.id, d.data()))
        .toList(growable: false);
  }

  Future<List<CallScanRecord>> fetchCallScans(
    String userId, {
    int limit = 100,
  }) async {
    final snap = await _callCollection(
      userId,
    ).orderBy('timestamp', descending: true).limit(limit).get();

    return snap.docs
        .map((d) => CallScanRecord.fromFirestore(d.id, d.data()))
        .toList(growable: false);
  }

  Future<List<ImageScanRecord>> fetchImageScans(
    String userId, {
    int limit = 100,
  }) async {
    final snap = await _imageCollection(
      userId,
    ).orderBy('timestamp', descending: true).limit(limit).get();

    return snap.docs
        .map((d) => ImageScanRecord.fromFirestore(d.id, d.data()))
        .toList(growable: false);
  }

  Future<DashboardStats> fetchDashboardStats(
    String userId, {
    int recentLimit = 8,
  }) async {
    final smsFuture = fetchSmsScans(userId, limit: 300);
    final callsFuture = fetchCallScans(userId, limit: 300);
    final imagesFuture = fetchImageScans(userId, limit: 300);

    final sms = await smsFuture;
    final calls = await callsFuture;
    final images = await imagesFuture;

    final all = <ScanHistoryItem>[
      ...sms.map((e) => e.toHistoryItem()),
      ...calls.map((e) => e.toHistoryItem()),
      ...images.map((e) => e.toHistoryItem()),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final totalScam = all.where(_isScam).length;
    final totalSuspicious = all.where(_isSuspicious).length;
    final totalScans = all.length;
    final totalSafe = totalScans - totalScam - totalSuspicious;

    ScanHistoryItem? latestByType(String type) {
      for (final item in all) {
        if (item.type == type) return item;
      }
      return null;
    }

    return DashboardStats(
      totalScans: totalScans,
      totalScamDetections: totalScam,
      totalSafeDetections: totalSafe < 0 ? 0 : totalSafe,
      totalSuspiciousDetections: totalSuspicious,
      scamRatePercent: totalScans == 0 ? 0 : (totalScam / totalScans) * 100,
      smsCount: sms.length,
      callCount: calls.length,
      imageCount: images.length,
      recentAlerts: all.where(_isScamOrSuspicious).take(recentLimit).toList(),
      latestSms: latestByType('sms'),
      latestCall: latestByType('call'),
      latestImage: latestByType('image'),
    );
  }

  Future<void> saveHistoryItem(ScanHistoryItem item) async {
    if (item.type == 'sms') {
      await saveSmsScan(
        SmsScanRecord(
          id: item.id,
          userId: item.userId,
          messageText: item.contentPreview,
          label: item.label,
          probability: item.probabilityOrScore,
          timestamp: item.timestamp,
          phoneNumber: item.sourceNumber,
          riskLevel: item.riskLevel,
          reportStatus: item.reportStatus,
          flags: item.flags,
          extra: item.details,
        ),
      );
      return;
    }

    if (item.type == 'call') {
      final details = item.details;
      await saveCallScan(
        CallScanRecord(
          id: item.id,
          userId: item.userId,
          transcriptText: item.contentPreview,
          label: item.label,
          probability: item.probabilityOrScore,
          timestamp: item.timestamp,
          phoneNumber: item.sourceNumber,
          callerName: details['callerName'] as String?,
          callType: details['callType'] as String?,
          durationSeconds: details['durationSeconds'] is num
              ? (details['durationSeconds'] as num).toInt()
              : null,
          riskLevel: item.riskLevel,
          reportStatus: item.reportStatus,
          flags: item.flags,
          extra: item.details,
        ),
      );
      return;
    }

    await saveImageScan(
      ImageScanRecord(
        id: item.id,
        userId: item.userId,
        label: item.label,
        probability: item.probabilityOrScore,
        timestamp: item.timestamp,
        imagePath: item.contentPreview,
        riskLevel: item.riskLevel,
        reportStatus: item.reportStatus,
        extra: item.details,
      ),
    );
  }

  Future<List<ScanHistoryItem>> loadHistory(
    String userId, {
    String? type,
    int limit = 100,
  }) async {
    if (type == 'sms') {
      final sms = await fetchSmsScans(userId, limit: limit);
      return sms.map((e) => e.toHistoryItem()).toList(growable: false);
    }

    if (type == 'call') {
      final calls = await fetchCallScans(userId, limit: limit);
      return calls.map((e) => e.toHistoryItem()).toList(growable: false);
    }

    if (type == 'image') {
      final images = await fetchImageScans(userId, limit: limit);
      return images.map((e) => e.toHistoryItem()).toList(growable: false);
    }

    final smsFuture = fetchSmsScans(userId, limit: limit);
    final callsFuture = fetchCallScans(userId, limit: limit);
    final imagesFuture = fetchImageScans(userId, limit: limit);

    final sms = await smsFuture;
    final calls = await callsFuture;
    final images = await imagesFuture;

    final merged = <ScanHistoryItem>[
      ...sms.map((e) => e.toHistoryItem()),
      ...calls.map((e) => e.toHistoryItem()),
      ...images.map((e) => e.toHistoryItem()),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return merged.take(limit).toList(growable: false);
  }

  Future<void> markReported(
    String userId,
    String historyId, {
    required Map<String, dynamic> reportMetadata,
  }) async {
    final now = FieldValue.serverTimestamp();
    final type = (reportMetadata['type'] as String? ?? '').toLowerCase();

    CollectionReference<Map<String, dynamic>>? targetCollection;
    if (type == 'sms') {
      targetCollection = _smsCollection(userId);
    } else if (type == 'call') {
      targetCollection = _callCollection(userId);
    } else if (type == 'image') {
      targetCollection = _imageCollection(userId);
    }

    if (targetCollection != null) {
      await targetCollection.doc(historyId).set({
        'reportStatus': 'reported',
        'reportedAt': now,
        'details': {'report': reportMetadata},
      }, SetOptions(merge: true));
    }

    await _reportsCollection(
      userId,
    ).add({...reportMetadata, 'history_id': historyId, 'created_at': now});
  }

  bool _isScam(ScanHistoryItem item) {
    final risk = item.riskLevel.toLowerCase();
    final label = item.label.toLowerCase();
    return label == 'spam' || risk == 'high';
  }

  bool _isSuspicious(ScanHistoryItem item) {
    return item.riskLevel.toLowerCase() == 'medium';
  }

  bool _isScamOrSuspicious(ScanHistoryItem item) {
    return _isScam(item) || _isSuspicious(item);
  }
}
