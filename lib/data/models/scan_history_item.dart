import 'package:cloud_firestore/cloud_firestore.dart';

class ScanHistoryItem {
  ScanHistoryItem({
    required this.id,
    required this.userId,
    required this.type,
    required this.sourceNumber,
    required this.contentPreview,
    required this.label,
    required this.probabilityOrScore,
    required this.riskLevel,
    required this.timestamp,
    required this.reportStatus,
    required this.details,
    required this.flags,
  });

  final String id;
  final String userId;
  final String type;
  final String sourceNumber;
  final String contentPreview;
  final String label;
  final double probabilityOrScore;
  final String riskLevel;
  final DateTime timestamp;
  final String reportStatus;
  final Map<String, dynamic> details;
  final List<String> flags;

  factory ScanHistoryItem.fromJson(Map<String, dynamic> json) {
    final sourceType =
      (json['sourceType'] as String?) ?? (json['type'] as String?) ?? 'unknown';
    final preview =
      (json['content_preview'] as String?) ??
      (json['messageText'] as String?) ??
      (json['transcriptText'] as String?) ??
      (json['imagePath'] as String?) ??
      (json['imageUrl'] as String?) ??
      (json['imageRef'] as String?) ??
      '';

    return ScanHistoryItem(
      id: (json['id'] as String?) ?? '',
      userId: (json['userId'] as String?) ?? (json['user_id'] as String?) ?? '',
      type: sourceType,
      sourceNumber:
        (json['source_number'] as String?) ??
        (json['phoneNumber'] as String?) ??
        (json['sender'] as String?) ??
        (json['callerName'] as String?) ??
        'unknown_source',
      contentPreview: preview,
      label: (json['label'] as String?) ?? 'unknown',
      probabilityOrScore: _asDouble(
      json['probability'] ?? json['probability_or_score'],
      ),
      riskLevel:
        (json['riskLevel'] as String?) ??
        (json['risk_level'] as String?) ??
        'unknown',
      timestamp: _asDateTime(json['timestamp']),
      reportStatus:
        (json['reportStatus'] as String?) ??
        (json['report_status'] as String?) ??
        'not_reported',
      details:
          (json['details'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      flags: (json['flags'] as List<dynamic>? ?? <dynamic>[])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'type': type,
      'source_number': sourceNumber,
      'content_preview': contentPreview,
      'label': label,
      'probability_or_score': probabilityOrScore,
      'risk_level': riskLevel,
      'timestamp': Timestamp.fromDate(timestamp),
      'report_status': reportStatus,
      'details': details,
      'flags': flags,
    };
  }

  ScanHistoryItem copyWith({String? reportStatus}) {
    return ScanHistoryItem(
      id: id,
      userId: userId,
      type: type,
      sourceNumber: sourceNumber,
      contentPreview: contentPreview,
      label: label,
      probabilityOrScore: probabilityOrScore,
      riskLevel: riskLevel,
      timestamp: timestamp,
      reportStatus: reportStatus ?? this.reportStatus,
      details: details,
      flags: flags,
    );
  }

  static double _asDouble(dynamic input) {
    if (input is num) {
      return input.toDouble();
    }
    return double.tryParse(input?.toString() ?? '') ?? 0.0;
  }

  static DateTime _asDateTime(dynamic input) {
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
}
