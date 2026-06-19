import 'package:cloud_firestore/cloud_firestore.dart';

enum AdminScanType { sms, calls, images }

class AdminUserRecord {
  AdminUserRecord({
    required this.userId,
    required this.email,
    required this.displayName,
  });

  final String userId;
  final String email;
  final String displayName;
}

class AdminScanRecord {
  AdminScanRecord({
    required this.id,
    required this.type,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.label,
    required this.probability,
    required this.riskLevel,
    required this.timestamp,
    required this.content,
    required this.flags,
  });

  final String id;
  final AdminScanType type;
  final String userId;
  final String userName;
  final String userEmail;
  final String label;
  final double probability;
  final String riskLevel;
  final DateTime timestamp;
  final String content;
  final List<String> flags;

  bool get isScam {
    final labelLower = label.toLowerCase();
    final riskLower = riskLevel.toLowerCase();
    return riskLower == 'high' ||
        labelLower.contains('spam') ||
        labelLower.contains('scam') ||
        labelLower.contains('fraud') ||
        labelLower.contains('fake') ||
        labelLower.contains('phishing');
  }

  bool get isSafe {
    final labelLower = label.toLowerCase();
    final riskLower = riskLevel.toLowerCase();
    return riskLower == 'low' ||
        labelLower == 'ham' ||
        labelLower.contains('safe') ||
        labelLower.contains('real') ||
        labelLower.contains('legit');
  }
}

class AdminDashboardData {
  AdminDashboardData({
    required this.users,
    required this.smsScans,
    required this.callScans,
    required this.imageScans,
  });

  final List<AdminUserRecord> users;
  final List<AdminScanRecord> smsScans;
  final List<AdminScanRecord> callScans;
  final List<AdminScanRecord> imageScans;

  int get totalSmsScans => smsScans.length;
  int get totalCallScans => callScans.length;
  int get totalImageScans => imageScans.length;

  List<AdminScanRecord> get allScans {
    final combined = <AdminScanRecord>[
      ...smsScans,
      ...callScans,
      ...imageScans,
    ];
    combined.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return combined;
  }

  int get totalScamDetections => allScans.where((scan) => scan.isScam).length;
  int get totalSafeDetections => allScans.where((scan) => scan.isSafe).length;
}

class AdminService {
  AdminService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<bool> validateAdminCredentials({
    required String email,
    required String password,
  }) async {
    final rawEmail = email.trim();
    final rawPassword = password.trim();
    if (rawEmail.isEmpty || rawPassword.isEmpty) {
      return false;
    }

    // Firestore-backed admin check using direct email + password matching.
    final exactQuery = await _firestore
        .collection('admin')
        .where('email', isEqualTo: rawEmail)
        .where('password', isEqualTo: rawPassword)
        .limit(1)
        .get();

    if (exactQuery.docs.isNotEmpty) {
      return true;
    }

    final lowercaseEmail = rawEmail.toLowerCase();
    if (lowercaseEmail == rawEmail) {
      return false;
    }

    final lowercaseQuery = await _firestore
        .collection('admin')
        .where('email', isEqualTo: lowercaseEmail)
        .where('password', isEqualTo: rawPassword)
        .limit(1)
        .get();

    return lowercaseQuery.docs.isNotEmpty;
  }

  Future<AdminDashboardData> loadAdminDashboardData() async {
    final usersSnapshot = await _firestore.collection('users').get();
    final users = usersSnapshot.docs.map(_mapUserRecord).toList(growable: false);
    final emailByUserId = <String, String>{
      for (final user in users)
        user.userId: user.email,
    };
    final nameByUserId = <String, String>{
      for (final user in users)
        user.userId: user.displayName,
    };

    final smsSnapshot = await _firestore.collectionGroup('sms_scans').get();
    final callSnapshot = await _firestore.collectionGroup('call_scans').get();
    final imageSnapshot = await _firestore.collectionGroup('image_scans').get();

    final smsScans = smsSnapshot.docs
        .map((doc) => _mapSmsScan(doc, emailByUserId, nameByUserId))
        .toList(growable: false)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final callScans = callSnapshot.docs
        .map((doc) => _mapCallScan(doc, emailByUserId, nameByUserId))
        .toList(growable: false)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final imageScans = imageSnapshot.docs
        .map((doc) => _mapImageScan(doc, emailByUserId, nameByUserId))
        .toList(growable: false)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return AdminDashboardData(
      users: users,
      smsScans: smsScans,
      callScans: callScans,
      imageScans: imageScans,
    );
  }

  AdminUserRecord _mapUserRecord(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return AdminUserRecord(
      userId: doc.id,
      email: (data['email'] ?? '').toString(),
      displayName: (data['fullName'] ?? data['name'] ?? '').toString(),
    );
  }

  AdminScanRecord _mapSmsScan(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    Map<String, String> emailByUserId,
    Map<String, String> nameByUserId,
  ) {
    final data = doc.data();
    final userId = _extractUserId(doc.reference);
    return AdminScanRecord(
      id: doc.id,
      type: AdminScanType.sms,
      userId: userId,
      userName: nameByUserId[userId] ?? '',
      userEmail: emailByUserId[userId] ?? '',
      label: (data['label'] ?? '').toString(),
      probability: _asDouble(data['probability'] ?? data['probability_or_score']),
      riskLevel: (data['riskLevel'] ?? data['risk_level'] ?? '').toString(),
      timestamp: _asDateTime(data['timestamp']),
      content:
          (data['messageText'] ??
                  data['content_preview'] ??
                  (data['details'] is Map<String, dynamic>
                      ? (data['details'] as Map<String, dynamic>)['raw_text']
                      : null) ??
                  '')
              .toString(),
      flags: _toStringList(data['flags']),
    );
  }

  AdminScanRecord _mapCallScan(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    Map<String, String> emailByUserId,
    Map<String, String> nameByUserId,
  ) {
    final data = doc.data();
    final details = _asMap(data['details']);
    final userId = _extractUserId(doc.reference);

    final mergedFlags = <String>{
      ..._toStringList(data['flags']),
      ..._toStringList(details['signals']),
    }.toList(growable: false);

    return AdminScanRecord(
      id: doc.id,
      type: AdminScanType.calls,
      userId: userId,
      userName: nameByUserId[userId] ?? '',
      userEmail: emailByUserId[userId] ?? '',
      label: (data['label'] ?? '').toString(),
      probability: _asDouble(data['probability'] ?? data['probability_or_score']),
      riskLevel: (data['riskLevel'] ?? data['risk_level'] ?? '').toString(),
      timestamp: _asDateTime(data['timestamp']),
      content:
          (data['transcriptText'] ?? data['content_preview'] ?? '').toString(),
      flags: mergedFlags,
    );
  }

  AdminScanRecord _mapImageScan(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    Map<String, String> emailByUserId,
    Map<String, String> nameByUserId,
  ) {
    final data = doc.data();
    final userId = _extractUserId(doc.reference);
    return AdminScanRecord(
      id: doc.id,
      type: AdminScanType.images,
      userId: userId,
      userName: nameByUserId[userId] ?? '',
      userEmail: emailByUserId[userId] ?? '',
      label: (data['label'] ?? '').toString(),
      probability: _asDouble(data['probability'] ?? data['probability_or_score']),
      riskLevel: (data['riskLevel'] ?? data['risk_level'] ?? '').toString(),
      timestamp: _asDateTime(data['timestamp']),
      content:
          (data['imagePath'] ??
                  data['imageUrl'] ??
                  data['imageRef'] ??
                  data['content_preview'] ??
                  '')
              .toString(),
      flags: _toStringList(data['flags']),
    );
  }

  String _extractUserId(DocumentReference<Map<String, dynamic>> reference) {
    final userDoc = reference.parent.parent;
    if (userDoc != null) {
      return userDoc.id;
    }

    final pathSegments = reference.path.split('/');
    if (pathSegments.length >= 2) {
      return pathSegments[1];
    }

    return 'unknown_user';
  }
}

double _asDouble(dynamic input) {
  if (input is num) {
    return input.toDouble();
  }
  return double.tryParse(input?.toString() ?? '') ?? 0.0;
}

DateTime _asDateTime(dynamic input) {
  if (input is Timestamp) {
    return input.toDate();
  }
  if (input is DateTime) {
    return input;
  }
  if (input is String) {
    return DateTime.tryParse(input) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

List<String> _toStringList(dynamic input) {
  if (input is List<dynamic>) {
    return input.map((item) => item.toString()).toList(growable: false);
  }
  return const <String>[];
}

Map<String, dynamic> _asMap(dynamic input) {
  if (input is Map<String, dynamic>) {
    return input;
  }
  if (input is Map) {
    return input.map(
      (key, value) => MapEntry(key.toString(), value),
    );
  }
  return const <String, dynamic>{};
}