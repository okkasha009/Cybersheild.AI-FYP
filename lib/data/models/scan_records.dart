import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cybershield_ai/data/models/scan_history_item.dart';

class SmsScanRecord {
  SmsScanRecord({
    required this.id,
    required this.userId,
    required this.messageText,
    required this.label,
    required this.probability,
    required this.timestamp,
    this.sourceType = 'sms',
    this.sender,
    this.phoneNumber,
    this.riskLevel = 'unknown',
    this.reportStatus = 'not_reported',
    this.flags = const <String>[],
    this.extra = const <String, dynamic>{},
  });

  final String id;
  final String userId;
  final String messageText;
  final String label;
  final double probability;
  final DateTime timestamp;
  final String sourceType;
  final String? sender;
  final String? phoneNumber;
  final String riskLevel;
  final String reportStatus;
  final List<String> flags;
  final Map<String, dynamic> extra;

  factory SmsScanRecord.fromFirestore(String docId, Map<String, dynamic> json) {
    return SmsScanRecord(
      id: (json['id'] as String?) ?? docId,
      userId: (json['userId'] as String?) ?? (json['user_id'] as String?) ?? '',
      messageText:
          (json['messageText'] as String?) ??
          (json['content_preview'] as String?) ??
          '',
      label: (json['label'] as String?) ?? 'unknown',
      probability: _asDouble(
        json['probability'] ?? json['probability_or_score'],
      ),
      timestamp: _asDateTime(json['timestamp']),
      sourceType:
          (json['sourceType'] as String?) ?? (json['type'] as String?) ?? 'sms',
      sender: (json['sender'] as String?),
      phoneNumber:
          (json['phoneNumber'] as String?) ??
          (json['source_number'] as String?),
      riskLevel:
          (json['riskLevel'] as String?) ??
          (json['risk_level'] as String?) ??
          'unknown',
      reportStatus:
          (json['reportStatus'] as String?) ??
          (json['report_status'] as String?) ??
          'not_reported',
      flags: (json['flags'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(growable: false),
      extra:
          (json['details'] as Map<String, dynamic>?) ??
          const <String, dynamic>{},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'messageText': messageText,
      'label': label,
      'probability': probability,
      'timestamp': Timestamp.fromDate(timestamp),
      'sourceType': sourceType,
      if (sender != null && sender!.isNotEmpty) 'sender': sender,
      if (phoneNumber != null && phoneNumber!.isNotEmpty)
        'phoneNumber': phoneNumber,
      'riskLevel': riskLevel,
      'reportStatus': reportStatus,
      'flags': flags,
      'details': extra,
    };
  }

  ScanHistoryItem toHistoryItem() {
    final source = (phoneNumber ?? sender ?? 'manual_input').trim();
    return ScanHistoryItem(
      id: id,
      userId: userId,
      type: 'sms',
      sourceNumber: source.isEmpty ? 'manual_input' : source,
      contentPreview: messageText,
      label: label,
      probabilityOrScore: probability,
      riskLevel: riskLevel,
      timestamp: timestamp,
      reportStatus: reportStatus,
      details: extra,
      flags: flags,
    );
  }
}

class CallScanRecord {
  CallScanRecord({
    required this.id,
    required this.userId,
    required this.transcriptText,
    required this.label,
    required this.probability,
    required this.timestamp,
    this.sourceType = 'call',
    this.phoneNumber,
    this.callerName,
    this.callType,
    this.durationSeconds,
    this.riskLevel = 'unknown',
    this.reportStatus = 'not_reported',
    this.flags = const <String>[],
    this.extra = const <String, dynamic>{},
  });

  final String id;
  final String userId;
  final String transcriptText;
  final String label;
  final double probability;
  final DateTime timestamp;
  final String sourceType;
  final String? phoneNumber;
  final String? callerName;
  final String? callType;
  final int? durationSeconds;
  final String riskLevel;
  final String reportStatus;
  final List<String> flags;
  final Map<String, dynamic> extra;

  factory CallScanRecord.fromFirestore(
    String docId,
    Map<String, dynamic> json,
  ) {
    return CallScanRecord(
      id: (json['id'] as String?) ?? docId,
      userId: (json['userId'] as String?) ?? (json['user_id'] as String?) ?? '',
      transcriptText:
          (json['transcriptText'] as String?) ??
          (json['content_preview'] as String?) ??
          '',
      label: (json['label'] as String?) ?? 'unknown',
      probability: _asDouble(
        json['probability'] ?? json['probability_or_score'],
      ),
      timestamp: _asDateTime(json['timestamp']),
      sourceType:
          (json['sourceType'] as String?) ??
          (json['type'] as String?) ??
          'call',
      phoneNumber:
          (json['phoneNumber'] as String?) ??
          (json['source_number'] as String?),
      callerName: (json['callerName'] as String?),
      callType: (json['callType'] as String?),
      durationSeconds: _asInt(json['durationSeconds'] ?? json['duration']),
      riskLevel:
          (json['riskLevel'] as String?) ??
          (json['risk_level'] as String?) ??
          'unknown',
      reportStatus:
          (json['reportStatus'] as String?) ??
          (json['report_status'] as String?) ??
          'not_reported',
      flags: (json['flags'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(growable: false),
      extra:
          (json['details'] as Map<String, dynamic>?) ??
          const <String, dynamic>{},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'transcriptText': transcriptText,
      'label': label,
      'probability': probability,
      'timestamp': Timestamp.fromDate(timestamp),
      'sourceType': sourceType,
      if (phoneNumber != null && phoneNumber!.isNotEmpty)
        'phoneNumber': phoneNumber,
      if (callerName != null && callerName!.isNotEmpty)
        'callerName': callerName,
      if (callType != null && callType!.isNotEmpty) 'callType': callType,
      if (durationSeconds != null) 'durationSeconds': durationSeconds,
      if (durationSeconds != null) 'duration': durationSeconds,
      'riskLevel': riskLevel,
      'reportStatus': reportStatus,
      'flags': flags,
      'details': extra,
    };
  }

  ScanHistoryItem toHistoryItem() {
    final source = (phoneNumber ?? callerName ?? 'unknown_number').trim();
    return ScanHistoryItem(
      id: id,
      userId: userId,
      type: 'call',
      sourceNumber: source.isEmpty ? 'unknown_number' : source,
      contentPreview: transcriptText,
      label: label,
      probabilityOrScore: probability,
      riskLevel: riskLevel,
      timestamp: timestamp,
      reportStatus: reportStatus,
      details: <String, dynamic>{
        ...extra,
        if (callType != null) 'callType': callType,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
        if (callerName != null) 'callerName': callerName,
      },
      flags: flags,
    );
  }
}

class ImageScanRecord {
  ImageScanRecord({
    required this.id,
    required this.userId,
    required this.label,
    required this.probability,
    required this.timestamp,
    this.sourceType = 'image',
    this.imagePath,
    this.imageUrl,
    this.imageRef,
    this.decisionSource,
    this.riskLevel = 'unknown',
    this.reportStatus = 'not_reported',
    this.extra = const <String, dynamic>{},
  });

  final String id;
  final String userId;
  final String label;
  final double probability;
  final DateTime timestamp;
  final String sourceType;
  final String? imagePath;
  final String? imageUrl;
  final String? imageRef;
  final String? decisionSource;
  final String riskLevel;
  final String reportStatus;
  final Map<String, dynamic> extra;

  factory ImageScanRecord.fromFirestore(
    String docId,
    Map<String, dynamic> json,
  ) {
    return ImageScanRecord(
      id: (json['id'] as String?) ?? docId,
      userId: (json['userId'] as String?) ?? (json['user_id'] as String?) ?? '',
      label: (json['label'] as String?) ?? 'unknown',
      probability: _asDouble(
        json['probability'] ?? json['probability_or_score'],
      ),
      timestamp: _asDateTime(json['timestamp']),
      sourceType:
          (json['sourceType'] as String?) ??
          (json['type'] as String?) ??
          'image',
      imagePath:
          (json['imagePath'] as String?) ??
          (json['content_preview'] as String?),
      imageUrl: (json['imageUrl'] as String?),
      imageRef: (json['imageRef'] as String?),
      decisionSource: (json['decisionSource'] as String?),
      riskLevel:
          (json['riskLevel'] as String?) ??
          (json['risk_level'] as String?) ??
          'unknown',
      reportStatus:
          (json['reportStatus'] as String?) ??
          (json['report_status'] as String?) ??
          'not_reported',
      extra:
          (json['details'] as Map<String, dynamic>?) ??
          const <String, dynamic>{},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'label': label,
      'probability': probability,
      'timestamp': Timestamp.fromDate(timestamp),
      'sourceType': sourceType,
      if (imagePath != null && imagePath!.isNotEmpty) 'imagePath': imagePath,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
      if (imageRef != null && imageRef!.isNotEmpty) 'imageRef': imageRef,
      if (decisionSource != null && decisionSource!.isNotEmpty)
        'decisionSource': decisionSource,
      'riskLevel': riskLevel,
      'reportStatus': reportStatus,
      'details': extra,
    };
  }

  ScanHistoryItem toHistoryItem() {
    final preview =
        imagePath ??
        imageUrl ??
        imageRef ??
        (extra['filename'] as String?) ??
        'image_scan';
    return ScanHistoryItem(
      id: id,
      userId: userId,
      type: 'image',
      sourceNumber: 'image_scan',
      contentPreview: preview,
      label: label,
      probabilityOrScore: probability,
      riskLevel: riskLevel,
      timestamp: timestamp,
      reportStatus: reportStatus,
      details: {
        ...extra,
        if (decisionSource != null) 'decision_source': decisionSource,
      },
      flags: const <String>[],
    );
  }
}

double _asDouble(dynamic input) {
  if (input is num) {
    return input.toDouble();
  }
  return double.tryParse(input?.toString() ?? '') ?? 0.0;
}

int? _asInt(dynamic input) {
  if (input is int) {
    return input;
  }
  if (input is num) {
    return input.toInt();
  }
  if (input is String) {
    return int.tryParse(input);
  }
  return null;
}

DateTime _asDateTime(dynamic input) {
  if (input is Timestamp) {
    return input.toDate();
  }
  if (input is DateTime) {
    return input;
  }
  if (input is String) {
    return DateTime.tryParse(input) ?? DateTime.now();
  }
  return DateTime.now();
}
